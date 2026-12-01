// Replay the installed WGSL using the ordinary WebIDL provider and the compiled grid guest.
import assert from 'node:assert/strict';
import {readFile, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';

const [install, guest, reference, output] = process.argv.slice(2);
if (!output) throw Error('usage: node browser_package.mjs installed-directory grid-guest.wasm cpu.bin output.bin');
const {stages:[stage]} = JSON.parse(await readFile(new URL('mix_word.shader.json', import.meta.url), 'utf8'));
const files = new Map(['browser.wasm', 'loader.mjs', 'mix_word.wgsl', 'mix_word.wgsl.manifest']
  .map(file => [file, path.join(install, file)]));
files.set('grid.wasm', guest);
for (const name of ['graphics-imports.mjs', 'host-bytes.mjs'])
  files.set(name, new URL('../../../../playground/src/' + name, import.meta.url));
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu', '--enable-webgpu-developer-features', '--ignore-gpu-blocklist',
  '--enable-features=Vulkan', '--disable-vulkan-surface', '--use-angle=vulkan']});
try {
  const page = await browser.newPage();
  let mismatch = false;
  await page.route('http://localhost/**', async route => {
    const file = new URL(route.request().url()).pathname.slice(1);
    if (!file) return route.fulfill({contentType:'text/html', body:''});
    if (!files.has(file)) return route.abort();
    let body = await readFile(files.get(file));
    if (mismatch && file.endsWith('.manifest'))
      body = Buffer.from(body.toString().replace('workgroup=8,8,1', 'workgroup=1,1,1'));
    return route.fulfill({body, contentType:file.endsWith('.mjs') ? 'text/javascript' : 'application/octet-stream'});
  });
  await page.goto('http://localhost/');
  for (const mode of ['short', 'shape', 'metadata', 'tiled']) {
    mismatch = mode === 'metadata';
    const result = await page.evaluate(async ({mode, workgroupSize}) => {
      const {loadComputeShader} = await import('./loader.mjs');
      const dispatch = {workgroupSize:mode === 'shape' ? [1,1,1] : workgroupSize, groups:[3,2,1],
        bytes:mode === 'short' ? 1532 : 1536};
      let wgsl;
      try { wgsl = await loadComputeShader('mix_word', dispatch); }
      catch (error) { return {rejected:error.message}; }
      const {openGraphics} = await import('./graphics-imports.mjs');
      const trace = {workgroupSize, shaders:[], bindings:[], dispatch:[], events:[]};
      function observe(type, method, callback) {
        const original = type.prototype[method];
        type.prototype[method] = function(...args) {
          const result = original.apply(this, args);
          callback(this, result, ...args);
          return result;
        };
      }
      observe(GPUDevice, 'createShaderModule', (device, _, descriptor) => {
        trace.shaders.push(descriptor.code);
        const info = device.adapterInfo;
        trace.adapter = Object.fromEntries(['vendor','device','description','driver','backend','isFallbackAdapter'].map(key => [key,info[key]]));
      });
      observe(GPUDevice,'createBindGroup', (_, result, descriptor) => {
        for (const entry of descriptor.entries) trace.bindings.push([entry.binding,entry.resource.offset,entry.resource.size]);
      });
      observe(GPUComputePassEncoder,'dispatchWorkgroups', (_, result, ...groups) => trace.dispatch.push(groups));
      observe(GPUQueue,'submit', () => trace.events.push('submit'));
      observe(GPUQueue,'onSubmittedWorkDone', (_, done) => done.then(() => trace.events.push('complete')));
      observe(GPUBuffer,'getMappedRange', (buffer, range) => {
        if (buffer.usage & GPUBufferUsage.MAP_READ) {
          trace.events.push('mapped');
          trace.bytes = Array.from(new Uint8Array(range));
        }
      });
      const gpu = await openGraphics([{path:'webgpu/mix_word.wgsl', wgsl}]);
      let instance, success = false;
      try {
        const context = {memory:() => new Uint8Array(instance.exports.memory.buffer)};
        const env = Object.fromEntries(Object.entries(gpu.imports).map(([name, fn]) =>
          [name, fn.wasm ?? ((...args) => fn(context, ...args))]));
        const module = await WebAssembly.compile(await (await fetch('grid.wasm')).arrayBuffer());
        instance = await WebAssembly.instantiate(module, {env, tower:{trap() { throw Error('grid guest trapped'); }}});
        instance.exports.tower_main();
        success = true;
      } finally { trace.frame = await gpu.finish(success); }
      return trace;
    }, {mode, workgroupSize:stage.workgroupSize});
    console.log(JSON.stringify({mode, chromium:browser.version(), ...result}));
    if (mode !== 'tiled') {
      assert.match(result.rejected, mode === 'metadata' ? /Incompatible mix_word compute asset/ : /Incompatible workgroup or binding/);
      continue;
    }
    assert.equal(result.frame.summary, 'Compute submission complete');
    assert.deepEqual(result.shaders, [await readFile(files.get('mix_word.wgsl'), 'utf8')]);
    assert.deepEqual(result.workgroupSize, [8,8,1]);
    assert.ok(result.shaders[0].includes('@workgroup_size(' + result.workgroupSize.join(', ') + ')'));
    assert.match(result.shaders[0], /@builtin\(num_workgroups\)/);
    assert.deepEqual(result.bindings, [[0,256,1536]]);
    assert.deepEqual(result.dispatch, [[3,2,1]]);
    assert.deepEqual(result.events, ['submit','complete','mapped']);
    assert.deepEqual(Buffer.from(result.bytes), await readFile(reference));
    await writeFile(output, Buffer.from(result.bytes));
  }
} finally { await browser.close(); }
