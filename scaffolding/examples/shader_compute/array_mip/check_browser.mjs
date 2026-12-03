// Run the same texture transport using a module created by the Wasm guest.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {copyFile, mkdir, readFile, readdir, writeFile} from 'node:fs/promises';
import {join, resolve} from 'node:path';
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';

const [wasm, cases, sealedShader, out, mode] = process.argv.slice(2);
if (!out) throw Error('usage: check_browser.mjs APP.wasm CASES_DIR|- REFERENCE.wgsl NEW_OUTPUT_DIR [--trace|--discard|--remap]');
if (mode && !['--trace','--discard','--remap'].includes(mode)) throw Error('Unexpected replay mode ' + mode);
await mkdir(out);
const origin = 'http://localhost';
const install = join(out, 'install');
await mkdir(install);
const files = new Map();
for (const [name, source, type] of [
  ['mip.wasm', wasm, 'application/wasm'],
  ['webgpu.mjs', new URL('webgpu.mjs', import.meta.url), 'text/javascript'],
  ...['graphics-imports.mjs','host-bytes.mjs'].map(name =>
    [name, new URL('../../../../playground/src/' + name, import.meta.url), 'text/javascript']),
]) {
  const path = join(install, name);
  await copyFile(source, path);
  files.set('/' + name, [path, type]);
}
const installed = await readdir(install);
const requests = [];
const ids = cases === '-' ? [] : [0,1,2];
for (const id of ids) for (const file of ['initial.bin', 'expected.bin']) {
  files.set('/' + id + '/' + file, [resolve(cases, String(id), file), 'application/octet-stream']);
}
const browser = await chromium.launch({executablePath: process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--use-angle=vulkan',
  '--enable-features=Vulkan','--disable-vulkan-surface','--ignore-gpu-blocklist',
]});
try {
  const page = await browser.newPage();
  await page.route('**/*', async route => {
    const {pathname, origin: requested} = new URL(route.request().url());
    requests.push({method:route.request().method(), pathname, origin:requested});
    if (requested !== origin) return route.abort();
    if (pathname === '/') return route.fulfill({contentType:'text/html', body:''});
    if (/^\/[012]\/mapped\.bin$/.test(pathname) && route.request().method() === 'POST') {
      await writeFile(join(out, pathname.slice(1,2) + '.bin'), route.request().postDataBuffer());
      return route.fulfill({body:''});
    }
    const source = files.get(pathname);
    if (!source) return route.abort();
    return route.fulfill({path:source[0], contentType:source[1]});
  });
  await page.goto(origin);
  const report = await page.evaluate(async ({moduleOnly, mode}) => {
    const {capture} = await import('./webgpu.mjs');
    let submitted, compilation;
    const records = [], borrows = [];
    const mips = new WeakMap();
    function observeBorrow(view, resourceId) {
      const mip = mips.get(view);
      if (!mip) throw Error('Expected a view created by this application');
      mip.resourceId = resourceId;
      borrows.push(mip);
    }
    function observeDevice(device) {
      // This receiver owns its disposable browser page. Each observer forwards
      // the original WebIDL call with its original receiver and arguments.
      function observe(owner, name, inspect) {
        const original = owner[name];
        owner[name] = function(...args) {
          const result = original.apply(this, args);
          inspect(result, ...args);
          return result;
        };
      }
      let shader, pipeline;
      observe(device, 'createShaderModule', (module, descriptor) => {
        if (shader) throw Error('Expected one guest module');
        shader = module;
        submitted = descriptor.code;
        compilation = module.getCompilationInfo();
      });
      if (!mode) return;
      const groups = new WeakMap();
      let textureId = 0;
      observe(device, 'createTexture', texture => {
        const textureIndex = textureId++;
        observe(texture, 'createView', (view, options) => {
          if (options.dimension !== '2d-array' || options.mipLevelCount !== 1) throw Error('Expected single mip array view');
          mips.set(view, {texture:textureIndex, level:options.baseMipLevel});
        });
      });
      const prepare = device.createComputePipelineAsync.bind(device);
      device.createComputePipelineAsync = async descriptor => {
        if (descriptor.compute.module !== shader) throw Error('Pipeline requires the guest shader');
        pipeline = await prepare(descriptor);
        return pipeline;
      };
      observe(device, 'createBindGroup', (group, descriptor) => {
        groups.set(group, descriptor.entries.map(e => ({binding:e.binding, ...mips.get(e.resource)})));
      });
      observe(device, 'createCommandEncoder', encoder => {
        observe(encoder, 'beginComputePass', pass => {
          let selected, index, entries;
          observe(pass, 'setPipeline', (_, p) => { selected = p; });
          observe(pass, 'setBindGroup', (_, i, group) => { index = i; entries = groups.get(group); });
          observe(pass, 'dispatchWorkgroups', (_, x,y,z) => {
            if (!pipeline || selected !== pipeline) throw Error('Unexpected mip pipeline');
            records.push({index, entries, groups:[x,y,z]});
          });
        });
      });
    }
    const result = await capture({observeDevice, observeBorrow:mode && observeBorrow, physicalOnly:true, moduleOnly, discard:mode === '--discard', async saveReadback(id, bytes) {
      const response = await fetch(id + '/mapped.bin', {method:'POST', body:bytes});
      if (!response.ok) throw Error('Failed saving mapped bytes');
    }});
    for (const message of (await compilation).messages) if (message.type === 'error') throw Error(message.message);
    return {...result, submitted, records, borrows};
  }, {moduleOnly:cases === '-', mode});
  const text = Buffer.from(report.submitted);
  delete report.submitted;
  assert.deepEqual(text, await readFile(sealedShader));
  assert.equal(report.shader, createHash('sha256').update(text).digest('hex'));
  assert.equal(report.span.size, text.length);
  if (mode) {
    const expected = [];
    const views = report.borrows;
    assert.equal(new Set(views.map(view => view.resourceId)).size, 18);
    assert.ok(views.every(view => Number.isInteger(view.resourceId) && view.resourceId > 0));
    const slots = mode === '--remap' ? [13,9] : [740,21];
    for (const [texture,[width,height,levels]] of [[128,128,8],[128,128,8],[19,15,2]].entries()) {
      const mips = views.filter(view => view.texture === texture);
      assert.deepEqual(mips.map(view => view.level), Array.from({length:levels}, (_,i) => i));
      for (let level = 1; level < levels; ++level) {
        expected.push({index:0, entries:[{binding:slots[0], ...mips[level-1]}, {binding:slots[1], ...mips[level]}],
          groups:[Math.ceil((width >> level)/8),Math.ceil((height >> level)/8),5]});
      }
    }
    assert.deepEqual(report.records, expected);
  }
  const paths = ['/', ...files.keys(), ...ids.map(id => '/' + id + '/mapped.bin')];
  assert.deepEqual(requests.map(r => [r.origin, r.method, r.pathname]).sort(),
    paths.map(p => [origin, p.endsWith('/mapped.bin') ? 'POST' : 'GET', p]).sort());
  report.requests = requests;
  report.installed = installed;
  report.fileOffset = (await readFile(wasm)).indexOf(text);
  assert.ok(report.fileOffset >= 0, 'submitted bytes absent from Wasm image');
  for (const id of ids) assert.deepEqual(await readFile(join(out,id+'.bin')), await readFile(join(cases,String(id),mode === '--discard' ? 'initial.bin' : 'expected.bin')));
  await writeFile(join(out, 'submitted.wgsl'), text);
  await writeFile(join(out, 'device.json'), JSON.stringify({...report, chromium:browser.version()},null,2)+'\n');
} finally { await browser.close(); }
