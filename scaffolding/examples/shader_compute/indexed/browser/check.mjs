// Observe the ordinary Wasm import boundary and the WebGPU calls it makes.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFile, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {chromium} from '../../../../../playground/node_modules/playwright/index.mjs';

const [app, group, binding, references, output] = process.argv.slice(2);
if (!output) throw Error('usage: node check.mjs app.wasm group binding cpu-directory output-directory');
const wasm = await readFile(app);
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu', '--enable-webgpu-developer-features', '--ignore-gpu-blocklist',
  '--disable-gpu-sandbox', '--enable-gpu', '--use-vulkan=native', '--enable-features=Vulkan', '--disable-vulkan-surface', '--use-angle=vulkan']});
try {
  for (const [packet, seed] of [['a', 4294967280], ['b', 305419896]]) {
    const page = await browser.newPage();
    await page.route('http://localhost/**', async route => {
      const name = new URL(route.request().url()).pathname.slice(1);
      if (!name) return route.fulfill({contentType:'text/html', body:''});
      if (!['graphics-imports.mjs','host-bytes.mjs'].includes(name)) throw Error('Unexpected request ' + name);
      return route.fulfill({contentType:'text/javascript', body:await readFile(
        new URL('../../../../../playground/src/' + name, import.meta.url))});
    });
    await page.goto('http://localhost/');
    const trace = await page.evaluate(async ({binary, seed}) => {
      const {openGraphics} = await import('./graphics-imports.mjs');
      const result = {modules:[], spans:[], layouts:[], bindings:[], groups:[], dispatches:[], events:[], packets:[]};
      function observe(type, method, after) {
        const original = type.prototype[method];
        type.prototype[method] = function(...args) {
          const value = original.apply(this, args);
          after(this, value, ...args);
          return value;
        };
      }
      const checks = [];
      observe(GPUDevice, 'createShaderModule', (device, module, descriptor) => {
        result.modules.push(descriptor.code);
        checks.push(module.getCompilationInfo().then(info => info.messages.map(m => m.message)));
        const info = device.adapterInfo;
        result.adapter = Object.fromEntries(['vendor','device','description','driver','backend','isFallbackAdapter']
          .map(key => [key,info[key]]));
      });
      observe(GPUComputePipeline, 'getBindGroupLayout', (_, layout, index) => result.layouts.push(index));
      observe(GPUDevice, 'createBindGroup', (_, group, {entries}) => {
        for (const {binding,resource} of entries) result.bindings.push([binding,resource.offset,resource.size]);
      });
      observe(GPUComputePassEncoder, 'setBindGroup', (_, value, index) => result.groups.push(index));
      observe(GPUComputePassEncoder, 'dispatchWorkgroups', (_, value, ...xyz) => result.dispatches.push(xyz));
      observe(GPUQueue, 'submit', () => result.events.push('submit'));
      observe(GPUQueue, 'onSubmittedWorkDone', (_, done) => done.then(() => result.events.push('complete')));
      observe(GPUBuffer, 'getMappedRange', (buffer, range) => {
        if (buffer.usage & GPUBufferUsage.MAP_READ) {
          result.events.push('mapped');
          result.packets.push([...new Uint8Array(range)]);
        }
      });
      const gpu = await openGraphics([]);
      let instance, success = false;
      try {
        const context = {memory:() => new Uint8Array(instance.exports.memory.buffer)};
        const env = Object.fromEntries(Object.entries(gpu.imports).map(([name, fn]) =>
          [name, fn.wasm ?? ((...args) => fn(context,...args))]));
        const create = env.webgpu_device_shader_module;
        env.webgpu_device_shader_module = (dev, offset, size) => {
          const source = context.memory().subarray(offset,offset + size);
          result.spans.push({offset,size,text:new TextDecoder('utf-8',{fatal:true}).decode(source)});
          return create(dev,offset,size);
        };
        env.indexed_seed = () => seed;
        const module = await WebAssembly.compile(Uint8Array.from(binary));
        result.imports = WebAssembly.Module.imports(module).map(i => i.name);
        instance = await WebAssembly.instantiate(module,{env, tower:{trap() { throw Error('Indexed application trapped'); }}});
        instance.exports.tower_main();
        success = true;
      } finally { result.frame = await gpu.finish(success); }
      result.messages = (await Promise.all(checks)).flat();
      return result;
    }, {binary:[...wasm], seed});
    await page.close();
    await writeFile(path.join(output,packet + '.json'),JSON.stringify({chromium:browser.version(),...trace},null,2));
    assert.equal(trace.spans.length,1);
    assert.equal(trace.adapter.isFallbackAdapter,false);
    const [{size,text}] = trace.spans;
    assert.deepEqual(trace.modules,[text]);
    assert.equal(size,Buffer.byteLength(text));
    assert.ok(wasm.indexOf(text) >= 0);
    assert.equal(wasm.indexOf(text),wasm.lastIndexOf(text));
    assert.ok(!trace.imports.includes('linked_words_bytes'));
    assert.match(text,new RegExp('^@group\\(' + Number(group) + '\\) @binding\\(' + Number(binding) + '\\) var<storage, read_write>'));
    assert.deepEqual(trace.layouts,[Number(group)]);
    assert.deepEqual(trace.groups,[Number(group)]);
    assert.deepEqual(trace.bindings,[[Number(binding),0,16]]);
    assert.deepEqual(trace.dispatches,[[1,1,1]]);
    assert.deepEqual(trace.events,['submit','complete','mapped']);
    assert.deepEqual(trace.messages,[]);
    assert.equal(trace.frame.summary,'Compute submission complete');
    const expected = await readFile(path.join(references,packet + '.cpu'));
    assert.equal(expected.length,28);
    assert.deepEqual(trace.packets,[[...expected]]);
    await writeFile(path.join(output,packet + '.gpu'),Buffer.from(trace.packets[0]));
    await writeFile(path.join(output,'module.wgsl'),text);
    console.log(packet,trace.adapter,createHash('sha256').update(expected).digest('hex'));
  }
} finally { await browser.close(); }
