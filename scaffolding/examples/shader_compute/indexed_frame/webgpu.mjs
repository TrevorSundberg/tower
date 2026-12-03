// Dawn transport. CPU inputs and expected bytes come from cases.tower.
import assert from 'node:assert/strict';
import {readFile, writeFile} from 'node:fs/promises';
const {create, globals} = await import(process.env.DAWN_MODULE ?? 'webgpu');

const [wasm, wgsl, inputFile, expectedFile, resultFile] = process.argv.slice(2);
const input = await readFile(inputFile);
const {instance} = await WebAssembly.instantiate(await readFile(wasm));
const {memory, module_address} = instance.exports;
const scratch = memory.grow(1) * 65536;
const start = module_address(scratch);
const size = new DataView(memory.buffer).getUint32(scratch, true);
const source = new Uint8Array(memory.buffer, start, size);
assert.deepEqual(Buffer.from(source), await readFile(wgsl));

Object.assign(globalThis, globals);
const gpu = create(['backend=vulkan']);
const adapter = await gpu.requestAdapter();
assert(adapter && !adapter.info.isFallbackAdapter, 'physical adapter required');
const {vendor, architecture, device: deviceId, description} = adapter.info;
const device = await adapter.requestDevice();
try {
  device.pushErrorScope('validation');
  const module = device.createShaderModule({code: new TextDecoder('utf-8', {fatal: true}).decode(source)});
  assert.deepEqual((await module.getCompilationInfo()).messages, []);
  const stage = GPUShaderStage.COMPUTE;
  const entries = [
    [[30, 'uniform'], [1, 'storage']],
    [[2, 'storage'], [3, 'read-only-storage']],
  ];
  const layouts = entries.map(group => device.createBindGroupLayout({entries:
    group.map(([binding, type]) => ({binding, visibility: stage, buffer: {type}}))}));
  const pipeline = await device.createComputePipelineAsync({layout: device.createPipelineLayout({bindGroupLayouts: layouts}),
    compute: {module, entryPoint: 'main'}});
  const frame = 128, control = 12, command = 906 * 4, before = 8, after = 16, assets = 6 * 16;
  const logical = [frame, control, command, assets];
  const bytes = [frame, control, before + command + after, assets];
  assert.equal(input.length, bytes.reduce((a, b) => a + b));
  const base = device.limits.minStorageBufferOffsetAlignment;
  const offsets = [0, 0, base - before, 0];
  let cursor = 0;
  const buffers = bytes.map((length, i) => {
    const buffer = device.createBuffer({size: offsets[i] + length, usage: GPUBufferUsage.COPY_SRC |
      GPUBufferUsage.COPY_DST | (i === 0 ? GPUBufferUsage.UNIFORM : GPUBufferUsage.STORAGE)});
    device.queue.writeBuffer(buffer, offsets[i], input.subarray(cursor, cursor + length));
    cursor += length;
    return buffer;
  });
  const groups = entries.map((group, g) => device.createBindGroup({layout: layouts[g], entries:
    group.map(([binding], j) => {
      const i = g * 2 + j;
      return {binding, resource: {buffer: buffers[i], offset: i === 2 ? base : 0, size: logical[i]}};
    })}));
  const dst = device.createBuffer({size: input.length, usage: GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST});
  const commands = device.createCommandEncoder();
  const pass = commands.beginComputePass();
  pass.setPipeline(pipeline);
  groups.forEach((group, i) => pass.setBindGroup(i, group));
  pass.dispatchWorkgroups(1, 1, 3);
  pass.end();
  cursor = 0;
  bytes.forEach((length, i) => {
    commands.copyBufferToBuffer(buffers[i], offsets[i], dst, cursor, length);
    cursor += length;
  });
  device.queue.submit([commands.finish()]);
  await device.queue.onSubmittedWorkDone();
  assert.equal(await device.popErrorScope(), null);
  await dst.mapAsync(GPUMapMode.READ);
  const actual = Buffer.from(new Uint8Array(dst.getMappedRange()));
  dst.unmap();
  await writeFile(resultFile, actual);
  assert.deepEqual(actual, await readFile(expectedFile));
  console.log(JSON.stringify({vendor, architecture, deviceId, description, backend: 'vulkan',
    fallback: adapter.info.isFallbackAdapter, completed: true, checkedBytes: actual.length}));
} finally {
  device.destroy();
}
