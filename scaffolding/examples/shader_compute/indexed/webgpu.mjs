// Browser API boundary. Both input and expected bytes come from the Tower CPU fixture.
import assert from 'node:assert/strict';
import {readFile, writeFile} from 'node:fs/promises';
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';

const [shader, input, expected, output, spirv] = process.argv.slice(2);
if (!output) throw Error('usage: node webgpu.mjs shader.wgsl input expected output OR app.wasm input expected output standalone.spv');
const code = spirv ? null : await readFile(shader, 'utf8');
const wasm = spirv ? [...await readFile(shader)] : null;
const packet = [...await readFile(input)];
const browser = await chromium.launch({executablePath: process.env.CHROMIUM, args: [
  '--enable-unsafe-webgpu', '--enable-webgpu-developer-features', '--ignore-gpu-blocklist',
  '--enable-features=Vulkan', '--disable-vulkan-surface', '--use-angle=vulkan',
]});
try {
  const page = await browser.newPage();
  await page.route('http://localhost/fixture', route => route.fulfill({contentType: 'text/html', body: ''}));
  await page.goto('http://localhost/fixture');
  const result = await page.evaluate(async ({code, packet, wasm}) => {
    const adapter = await navigator.gpu.requestAdapter();
    if (!adapter) throw Error('WebGPU adapter unavailable');
    const {vendor, device: deviceId, description, backend, driver, isFallbackAdapter} = adapter.info;
    const requiredLimits = {maxBindGroups: 4, maxBindingsPerBindGroup: 24};
    const device = await adapter.requestDevice({requiredLimits});
    try {
      device.pushErrorScope('validation');
      let module;
      let cross;
      if (wasm) {
        const {instance} = await WebAssembly.instantiate(Uint8Array.from(wasm), {env: {
          browser_create_module(offset, size) {
            const source = new Uint8Array(instance.exports.memory.buffer, offset, size);
            module = device.createShaderModule({code: new TextDecoder('utf-8', {fatal: true}).decode(source)});
            return 1;
          },
        }});
        const app = instance.exports;
        app.tower_main();
        if (app.install_words() !== 1) throw Error('Static shader installation failed');
        cross = [...new Uint8Array(app.memory.buffer, app.cross_data(), app.cross_size())];
      } else {
        module = device.createShaderModule({code});
      }
      const {messages} = await module.getCompilationInfo();
      if (messages.length) throw Error(messages.map(m => m.type + ': ' + m.message).join('\n'));
      const pipeline = await device.createComputePipelineAsync({layout: 'auto', compute: {module, entryPoint: 'main'}});
      const storage = device.createBuffer({size: packet.length, usage: GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_SRC, mappedAtCreation: true});
      new Uint8Array(storage.getMappedRange()).set(packet);
      storage.unmap();
      const copy = device.createBuffer({size: packet.length, usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ});
      const group = device.createBindGroup({layout: pipeline.getBindGroupLayout(3),
        entries: [{binding: 23, resource: {buffer: storage, size: 4 * Uint32Array.BYTES_PER_ELEMENT}}]});
      const encoder = device.createCommandEncoder();
      const pass = encoder.beginComputePass();
      pass.setPipeline(pipeline);
      pass.setBindGroup(3, group);
      pass.dispatchWorkgroups(1, 1, 1);
      pass.end();
      encoder.copyBufferToBuffer(storage, 0, copy, 0, packet.length);
      device.queue.submit([encoder.finish()]);
      await device.queue.onSubmittedWorkDone();
      const error = await device.popErrorScope();
      if (error) throw Error(error.message);
      await copy.mapAsync(GPUMapMode.READ);
      const bytes = [...new Uint8Array(copy.getMappedRange())];
      copy.unmap();
      return {bytes, cross, vendor, deviceId, description, backend, driver, isFallbackAdapter, requiredLimits,
        maxBindGroups: device.limits.maxBindGroups, maxBindingsPerBindGroup: device.limits.maxBindingsPerBindGroup,
        shaderMessages: messages.length, queueCompleted: true};
    } finally { device.destroy(); }
  }, {code, packet, wasm});
  if (spirv) assert.deepEqual(Buffer.from(result.cross), await readFile(spirv));
  console.log(JSON.stringify({chromium: browser.version(), ...result}));
  await writeFile(output, Buffer.from(result.bytes));
  assert.deepEqual(Buffer.from(result.bytes), await readFile(expected));
} finally { await browser.close(); }
