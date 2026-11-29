const output = document.querySelector('#output');
const prefix = 256;
const suffix = 12;
const wordSize = Uint32Array.BYTES_PER_ELEMENT;
const events = [];
function record(operation, fields = {}) {
  events.push({operation, ...fields});
  output.textContent = events.map(e => JSON.stringify(e)).join('\n');
}

async function asset(name) {
  const response = await fetch(name);
  if (!response.ok) throw Error(name + ' HTTP ' + response.status);
  return response;
}

async function execute() {
  const adapter = await navigator.gpu?.requestAdapter();
  if (!adapter) throw Error('No WebGPU adapter on this origin');
  const info = adapter.info;
  record('adapter', Object.fromEntries(['vendor', 'device', 'description', 'backend', 'driver',
    'architecture', 'type', 'isFallbackAdapter'].map(k => [k, info[k]])));
  const [code, input, expected] = await Promise.all([
    asset('mix_word.wgsl').then(r => r.text()),
    asset('input.bin').then(r => r.arrayBuffer()),
    asset('expected.bin').then(r => r.arrayBuffer()),
  ]);
  const size = input.byteLength;
  const payload = size - prefix - suffix;
  const count = payload / wordSize;
  if (expected.byteLength !== size || !Number.isInteger(count) || count <= 0)
    throw Error('Invalid guarded word fixture');

  const device = await adapter.requestDevice();
  let storage, readback, submitted = false, mapped = false;
  const errors = [];
  device.addEventListener('uncapturederror', e => errors.push(e.error.message));
  try {
    const limits = device.limits;
    record('limits', {storageAlignment: limits.minStorageBufferOffsetAlignment,
      maxWorkgroups: limits.maxComputeWorkgroupsPerDimension, maxStorageBinding: limits.maxStorageBufferBindingSize});
    if (prefix % limits.minStorageBufferOffsetAlignment || count > limits.maxComputeWorkgroupsPerDimension ||
        payload > limits.maxStorageBufferBindingSize || size > limits.maxBufferSize)
      throw Error('Guarded fixture exceeds device limits');

    const module = device.createShaderModule({label: 'Tower mix_word', code});
    const pipeline = await device.createComputePipelineAsync({layout: 'auto', compute: {module, entryPoint: 'main'}});
    storage = device.createBuffer({label: 'words and guards', size,
      usage: GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_SRC | GPUBufferUsage.COPY_DST});
    readback = device.createBuffer({label: 'readback', size, usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ});
    record('buffers', {size, storageUsage: storage.usage, readbackUsage: readback.usage});
    device.pushErrorScope('validation');
    const group = device.createBindGroup({layout: pipeline.getBindGroupLayout(0),
      entries: [{binding: 0, resource: {buffer: storage, offset: prefix, size: payload}}]});
    const bindingError = await device.popErrorScope();
    if (bindingError) throw Error(bindingError.constructor.name + ': ' + bindingError.message);
    record('bind group', {group: 0, binding: 0, offset: prefix, bytes: payload});
    device.pushErrorScope('validation');
    device.queue.writeBuffer(storage, 0, input);
    submitted = true;
    record('writeBuffer', {offset: 0, bytes: size});
    const encoder = device.createCommandEncoder();
    const pass = encoder.beginComputePass();
    pass.setPipeline(pipeline);
    pass.setBindGroup(0, group);
    pass.dispatchWorkgroups(count, 1, 1);
    pass.end();
    record('dispatchWorkgroups', {x: count, y: 1, z: 1});
    encoder.copyBufferToBuffer(storage, 0, readback, 0, size);
    record('copyBufferToBuffer', {from: storage.label, to: readback.label, bytes: size});
    device.queue.submit([encoder.finish()]);
    record('submit', {commandBuffers: 1});
    await device.queue.onSubmittedWorkDone();
    submitted = false;
    record('queue complete');
    const commandError = await device.popErrorScope();
    if (commandError) throw Error(commandError.constructor.name + ': ' + commandError.message);

    await readback.mapAsync(GPUMapMode.READ);
    mapped = true;
    const actual = new Uint8Array(readback.getMappedRange()).slice();
    record('mapped read', {bytes: actual.length});
    const reference = new Uint8Array(expected);
    const mismatch = actual.findIndex((byte, i) => byte !== reference[i]);
    if (mismatch !== -1) throw Error('Byte ' + mismatch + ' expected ' + reference[mismatch] + ', got ' + actual[mismatch]);
    if (errors.length) throw Error(errors.join('\n'));
    const view = new DataView(actual.buffer, prefix, payload);
    record('match', {words: Array.from({length: count}, (_, i) => view.getUint32(i * wordSize, true)),
      prefixBytes: prefix, suffixBytes: suffix, checkedBytes: actual.length});
    return actual;
  } finally {
    try {
      if (submitted) await device.queue.onSubmittedWorkDone();
    } finally {
      if (mapped) { readback.unmap(); record('unmap'); }
      if (readback) { readback.destroy(); record('destroy readback'); }
      if (storage) { storage.destroy(); record('destroy storage'); }
      device.destroy();
      record('destroy device');
    }
  }
}

window.computeResult = execute().then(bytes => ({events, bytes: Array.from(bytes)}),
  error => { record('failure', {message: error.message}); return {events, error: error.message}; });
