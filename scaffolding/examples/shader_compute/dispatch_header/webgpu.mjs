// Browser transport for the Tower packet.tower layout.
import assert from 'node:assert/strict';
import {readFile, writeFile} from 'node:fs/promises';
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';

const [shader, input, expected, output] = process.argv.slice(2);
if (!output) throw Error('usage: node webgpu.mjs shader.wgsl batch.input batch.expected batch.output');
const code = await readFile(shader, 'utf8');
const packet = [...await readFile(input)];
const browser = await chromium.launch({executablePath: process.env.CHROMIUM, args: [
  '--enable-unsafe-webgpu', '--enable-webgpu-developer-features', '--ignore-gpu-blocklist',
  '--enable-features=Vulkan', '--disable-vulkan-surface', '--use-angle=vulkan',
]});
try {
  const page = await browser.newPage();
  await page.route('http://localhost/fixture', route => route.fulfill({contentType: 'text/html', body: ''}));
  await page.goto('http://localhost/fixture');
  const {bytes, ...receipt} = await page.evaluate(async ({code, packet}) => {
    const adapter = await navigator.gpu.requestAdapter();
    if (!adapter) throw Error('WebGPU adapter unavailable');
    const {vendor, device: deviceId, description, backend, driver, isFallbackAdapter} = adapter.info;
    const requiredLimits = {maxBindGroups: 4, maxBindingsPerBindGroup: 24};
    const device = await adapter.requestDevice({requiredLimits});
    try {
      device.pushErrorScope('validation');
      const module = device.createShaderModule({code});
      const {messages} = await module.getCompilationInfo();
      if (messages.length) throw Error(messages.map(m => m.type + ': ' + m.message).join('\n'));
      const pipeline = await device.createComputePipelineAsync({layout: 'auto', compute: {module, entryPoint: 'main'}});
      const word = Uint32Array.BYTES_PER_ELEMENT;
      const storageBytes = 64 * word, indirectBytes = 8 * word, argumentOffset = 2 * word, copyBytes = 4 * word;
      const stride = storageBytes + indirectBytes;
      const cases = packet.length / stride;
      if (!Number.isInteger(cases) || cases === 0) throw Error('invalid packet batch');
      const make = (size, usage) => device.createBuffer({size, usage});
      const upload = device.createBuffer({size: packet.length, usage: GPUBufferUsage.COPY_SRC, mappedAtCreation: true});
      new Uint8Array(upload.getMappedRange()).set(packet);
      upload.unmap();
      const transfer = GPUBufferUsage.COPY_DST | GPUBufferUsage.COPY_SRC;
      const storage = make(storageBytes, GPUBufferUsage.STORAGE | transfer);
      const indirect = make(indirectBytes, GPUBufferUsage.INDIRECT | transfer);
      const readback = make(packet.length, GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ);
      const group = device.createBindGroup({layout: pipeline.getBindGroupLayout(3),
        entries: [{binding: 23, resource: {buffer: storage, size: storageBytes}}]});
      const encoder = device.createCommandEncoder();
      for (let offset = 0; offset < packet.length; offset += stride) {
        encoder.copyBufferToBuffer(upload, offset, storage, 0, storageBytes);
        encoder.copyBufferToBuffer(upload, offset + storageBytes, indirect, 0, indirectBytes);
        const pass = encoder.beginComputePass();
        pass.setPipeline(pipeline);
        pass.setBindGroup(3, group);
        pass.dispatchWorkgroups(1, 1, 1);
        pass.end();
        encoder.copyBufferToBuffer(storage, 0, indirect, argumentOffset, copyBytes);
        encoder.copyBufferToBuffer(storage, 0, readback, offset, storageBytes);
        encoder.copyBufferToBuffer(indirect, 0, readback, offset + storageBytes, indirectBytes);
      }
      device.queue.submit([encoder.finish()]);
      await device.queue.onSubmittedWorkDone();
      const error = await device.popErrorScope();
      if (error) throw Error(error.message);
      await readback.mapAsync(GPUMapMode.READ);
      const bytes = [...new Uint8Array(readback.getMappedRange())];
      readback.unmap();
      return {bytes, vendor, deviceId, description, backend, driver, isFallbackAdapter, requiredLimits,
        maxBindGroups: device.limits.maxBindGroups, maxBindingsPerBindGroup: device.limits.maxBindingsPerBindGroup,
        cases, storageBytes, indirectBytes, argumentOffset, copyBytes, submissions: 1, queueCompleted: true, mapped: true};
    } finally { device.destroy(); }
  }, {code, packet});
  console.log(JSON.stringify({chromium: browser.version(), ...receipt}));
  assert.equal(receipt.isFallbackAdapter, false);
  await writeFile(output, Buffer.from(bytes));
  assert.deepEqual(Buffer.from(bytes), await readFile(expected));
} finally { await browser.close(); }
