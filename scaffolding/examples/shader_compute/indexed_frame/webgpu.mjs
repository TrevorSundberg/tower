// Dawn receiver for the installed Wasm application. Only the caller owns the
// encoder, the pass disposition, the backing buffers and the readback.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFile, writeFile} from 'node:fs/promises';
import {openBorrowedGraphics} from '../../../../playground/src/graphics-imports.mjs';
const {create, globals} = await import(process.env.DAWN_MODULE ?? 'webgpu');

const args = process.argv.slice(2);
const cancel = args.at(-1) === '--cancel';
if (cancel) args.pop();
let requested;
if (args.at(-2) === '--active') {
  const count = args.pop();
  args.pop();
  assert.match(count, /^\d+$/, 'expected an unsigned group count');
  requested = Number(count);
  assert(requested <= 0xffffffff, 'group count must fit u32');
}
const wasm = args.shift();
// Older check scripts pass the standalone shader for a post-run comparison.
const reference = args.length === 4 ? args.shift() : undefined;
assert.equal(args.length, 3, 'expected app.wasm [reference.wgsl] input.bin expected.bin result.bin [--active COUNT] [--cancel]');
const [inputFile, expectedFile, resultFile] = args;
const [binary, input] = await Promise.all([readFile(wasm), readFile(inputFile)]);
const compiled = await WebAssembly.compile(binary);
Object.assign(globalThis, globals);
const gpu = create(['backend=vulkan']);
const adapter = await gpu.requestAdapter();
assert(adapter, 'WebGPU adapter required');
assert.equal(adapter.info.isFallbackAdapter, false, 'physical adapter required');
const {vendor, architecture, device: deviceId, description} = adapter.info;
const device = await adapter.requestDevice();
const session = await openBorrowedGraphics(device);
try {
  device.pushErrorScope('validation');
  let app, source, module;
  const env = {};
  const memory = () => new Uint8Array(app.memory.buffer);
  for (const {module, name} of WebAssembly.Module.imports(compiled)) {
    const fn = session.imports[name];
    assert(module === 'env' && fn, 'Unresolved guest import ' + module + '.' + name);
    env[name] = fn.wasm ?? ((...args) => fn({memory}, ...args));
  }
  app = (await WebAssembly.instantiate(compiled, {env})).exports;
  const deviceHandle = env.browser_device();
  const createShaderModule = device.createShaderModule;
  device.createShaderModule = function(descriptor) {
    source = Buffer.from(descriptor.code);
    module = createShaderModule.call(this, descriptor);
    return module;
  };
  let pipeline;
  try { pipeline = app.create_pipeline(deviceHandle); }
  finally { delete device.createShaderModule; }
  assert(pipeline && module && source.length && binary.includes(source), 'expected embedded WGSL');
  assert.deepEqual((await module.getCompilationInfo()).messages, []);

  const frame = 128, control = 12, command = 906 * 4, before = 8, after = 16, assets = 6 * 16;
  const logical = [frame, control, command, assets];
  if (process.env.INDEXED_FRAME_STORAGE_BYTES) {
    const sizes = process.env.INDEXED_FRAME_STORAGE_BYTES.split(',').map(Number);
    assert.equal(sizes.length, 3);
    sizes.forEach((size, i) => {
      assert(Number.isInteger(size) && size > 0 && size <= logical[i + 1]);
      logical[i + 1] = size;
    });
  }
  const bytes = [frame, control, before + command + after, assets];
  assert.equal(input.length, bytes.reduce((a, b) => a + b));
  const base = Math.max(before, device.limits.minStorageBufferOffsetAlignment);
  const offsets = [0, 0, base - before, 0];
  const bindings = [0, 0, base, 0];
  let cursor = 0;
  const buffers = bytes.map((length, i) => {
    const buffer = device.createBuffer({size: offsets[i] + length, usage: GPUBufferUsage.COPY_SRC |
      GPUBufferUsage.COPY_DST | (i === 0 ? GPUBufferUsage.UNIFORM : GPUBufferUsage.STORAGE)});
    device.queue.writeBuffer(buffer, offsets[i], input.subarray(cursor, cursor + length));
    cursor += length;
    return buffer;
  });
  const slices = buffers.flatMap((buffer, i) =>
    [session.borrow(buffer), BigInt(bindings[i]), BigInt(logical[i])]);
  const dst = device.createBuffer({size: input.length, usage: GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST});
  let commands = device.createCommandEncoder();
  const pass = commands.beginComputePass();
  const groups = [];
  const createBindGroup = device.createBindGroup;
  device.createBindGroup = function(descriptor) {
    groups.push(descriptor.entries.map(({binding, resource}) =>
      [binding, buffers.indexOf(resource.buffer), resource.offset, resource.size]));
    return createBindGroup.call(this, descriptor);
  };
  const dispatches = [];
  const dispatch = pass.dispatchWorkgroups;
  pass.dispatchWorkgroups = function(x, y, z) {
    dispatches.push([x, y, z]);
    return dispatch.call(this, x, y, z);
  };
  let passHandle, active;
  try {
    const cancelled = new Error('caller cancelled the recorded pass');
    const record = () => session.recordComputePass(pass, id => {
      passHandle = id;
      assert.throws(() => env.webgpu_compute_end(id), /expired/);
      if (requested === undefined) {
        app.record_component(deviceHandle, id, pipeline, ...slices);
        active = 3;
      } else {
        active = app.record_component_prefix(deviceHandle, id, pipeline, ...slices, requested);
      }
      if (cancel) throw cancelled;
    });
    if (cancel) assert.throws(record, error => error === cancelled);
    else record();
  } finally {
    delete pass.dispatchWorkgroups;
    delete device.createBindGroup;
    pass.end();
  }
  assert.deepEqual(dispatches, [[1, 1, active]]);
  const assetBinding = Number(process.env.INDEXED_FRAME_EXPECT_ASSET_BINDING ?? 3);
  assert.deepEqual(groups, [[[30, 0, 0, frame], [1, 1, 0, logical[1]]],
    [[2, 2, base, logical[2]], [assetBinding, 3, 0, logical[3]]]]);
  assert.throws(() => env.webgpu_compute_dispatch(passHandle, 1, 1, 3), /expired/);
  // Drop the recorded commands. A fresh copy-only encoder inspects all four
  // original buffers without ever submitting the cancelled dispatch.
  if (cancel) commands = device.createCommandEncoder();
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
  assert.deepEqual(actual, cancel ? input : await readFile(expectedFile));
  if (reference) assert.deepEqual(source, await readFile(reference));
  await writeFile(resultFile + '.wgsl', source);
  console.log(JSON.stringify({vendor, architecture, deviceId, description, backend:'vulkan',
    fallback:adapter.info.isFallbackAdapter, groups, requested, dispatches, shaderBytes:source.length,
    shaderSha256:createHash('sha256').update(source).digest('hex'), cancelled:cancel,
    completed:true, checkedBytes:actual.length}));
} finally {
  try { await session.finish(false); }
  finally { device.destroy(); }
}
