// Run the same texture transport using a module created by the Wasm guest.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {mkdir, readFile, writeFile} from 'node:fs/promises';
import {join, resolve} from 'node:path';
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';

const [wasm, cases, sealedShader, out, mode] = process.argv.slice(2);
if (!out) throw Error('usage: check_browser.mjs APP.wasm CASES_DIR|- REFERENCE.wgsl NEW_OUTPUT_DIR [--trace|--discard]');
if (mode && !['--trace','--discard'].includes(mode)) throw Error('Unexpected replay mode ' + mode);
await mkdir(out);
const origin = 'http://localhost';
const files = new Map([['/mip.wasm', [resolve(wasm), 'application/wasm']],
  ['/reduce.wgsl.manifest', [resolve(sealedShader + '.manifest'), 'text/plain']]]);
for (const name of ['webgpu.mjs', 'graphics-imports.mjs', 'host-bytes.mjs']) {
  const path = name === 'webgpu.mjs' ? name : '../../../../playground/src/' + name;
  files.set('/' + name, [new URL(path, import.meta.url).pathname, 'text/javascript']);
}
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
    const records = [];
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
      const mips = new WeakMap(), groups = new WeakMap();
      observe(device, 'createTexture', texture => {
        observe(texture, 'createView', (view, options) => {
          if (options.dimension !== '2d-array' || options.mipLevelCount !== 1) throw Error('Expected single mip array view');
          mips.set(view, options.baseMipLevel);
        });
      });
      const prepare = device.createComputePipelineAsync.bind(device);
      device.createComputePipelineAsync = async descriptor => {
        if (descriptor.compute.module !== shader) throw Error('Pipeline requires the guest shader');
        pipeline = await prepare(descriptor);
        return pipeline;
      };
      observe(device, 'createBindGroup', (group, descriptor) => {
        groups.set(group, descriptor.entries.map(e => [e.binding, mips.get(e.resource)]));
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
    const result = await capture({observeDevice, physicalOnly:true, moduleOnly, discard:mode === '--discard', async saveReadback(id, bytes) {
      const response = await fetch(id + '/mapped.bin', {method:'POST', body:bytes});
      if (!response.ok) throw Error('Failed saving mapped bytes');
    }});
    for (const message of (await compilation).messages) if (message.type === 'error') throw Error(message.message);
    return {...result, submitted, records};
  }, {moduleOnly:cases === '-', mode});
  const text = Buffer.from(report.submitted);
  delete report.submitted;
  assert.deepEqual(text, await readFile(sealedShader));
  assert.equal(report.shader, createHash('sha256').update(text).digest('hex'));
  assert.equal(report.span.size, text.length);
  if (mode) {
    const expected = [];
    for (const [width,height,levels] of [[128,128,8],[128,128,8],[19,15,2]]) {
      for (let level = 1; level < levels; ++level) {
        expected.push({index:0, entries:[[740,level-1],[21,level]],
          groups:[Math.ceil((width >> level)/8),Math.ceil((height >> level)/8),5]});
      }
    }
    assert.deepEqual(report.records, expected);
  }
  report.fileOffset = (await readFile(wasm)).indexOf(text);
  assert.ok(report.fileOffset >= 0, 'submitted bytes absent from Wasm image');
  for (const id of ids) assert.deepEqual(await readFile(join(out,id+'.bin')), await readFile(join(cases,String(id),mode === '--discard' ? 'initial.bin' : 'expected.bin')));
  await writeFile(join(out, 'submitted.wgsl'), text);
  await writeFile(join(out, 'device.json'), JSON.stringify({...report, chromium:browser.version()},null,2)+'\n');
} finally { await browser.close(); }
