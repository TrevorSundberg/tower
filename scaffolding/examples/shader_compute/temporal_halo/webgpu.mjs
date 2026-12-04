// Browser device transport. Both expected packets come from oracle.tower.
async function bytes(name) {
  const response = await fetch(name);
  if (!response.ok) throw Error(`${name} HTTP ${response.status}`);
  return new Uint8Array(await response.arrayBuffer());
}

async function digest(data) {
  const hash = new Uint8Array(await crypto.subtle.digest('SHA-256', data));
  return Array.from(hash, b => b.toString(16).padStart(2, '0')).join('');
}

export async function dispatch(device, name, expectedFile, width, height, prefix = '', planes) {
  const [code, initial, expected] = await Promise.all([name, prefix + 'initial.bin', prefix + expectedFile].map(bytes));
  const packet = await readback(device, code, initial, width, height, planes);
  const offset = packet.findIndex((b,i) => b !== expected[i]);
  if (expected.length !== packet.length || offset >= 0) throw Error(`${prefix}${name} byte ${offset}: ${packet[offset]} expected ${expected[offset]}`);
  return {name, width, height, prefix, shader:await digest(code), completed:true, bytes:packet.length, readback:await digest(packet)};
}

export async function readback(device, code, initial, width, height, planes) {
  const module = device.createShaderModule({code: new TextDecoder().decode(code)});
  const info = await module.getCompilationInfo();
  for (const msg of info.messages) if (msg.type === 'error') throw Error(msg.message);
  const layers = planes ? 5 : 4, pixelBytes = 16;
  const row = width * pixelBytes, pitch = Math.ceil(row / 256) * 256;
  if (initial.length !== row * height * layers) throw Error('fixture size');
  const entries = [
    {binding: planes ? 100 : 0, visibility: GPUShaderStage.COMPUTE, texture: {sampleType: 'unfilterable-float'}},
    {binding: 1, visibility: GPUShaderStage.COMPUTE, storageTexture: {format: 'rgba32float', access: 'write-only'}}
  ];
  if (planes) entries.push({...entries[0], binding: planes.secondSlot});
  const layout = device.createBindGroupLayout({entries});
  const layouts = planes ? [device.createBindGroupLayout({entries: []}), layout] : [layout];
  const pipeline = await device.createComputePipelineAsync({layout: device.createPipelineLayout({bindGroupLayouts:layouts}),
    compute: {module, entryPoint: 'main'}});
  const size = [width, height, layers];
  const texture = device.createTexture({size, format:'rgba32float', usage:GPUTextureUsage.COPY_DST |
      GPUTextureUsage.COPY_SRC | GPUTextureUsage.STORAGE_BINDING | GPUTextureUsage.TEXTURE_BINDING});
  const buffer = device.createBuffer({size: pitch * height * layers, usage:GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ});
  try {
    device.queue.writeTexture({texture}, initial, {bytesPerRow: row, rowsPerImage: height}, size);
    const inputLayers = planes?.swap ? [3,2,1] : [1,2,3];
    const group = device.createBindGroup({layout, entries: entries.map(({binding}, i) => ({binding, resource:
      texture.createView({dimension:'2d', baseArrayLayer: inputLayers[i], arrayLayerCount: 1})}))});
    const encoder = device.createCommandEncoder();
    const pass = encoder.beginComputePass();
    pass.setPipeline(pipeline);
    if (planes) pass.setBindGroup(0, device.createBindGroup({layout: layouts[0], entries: []}));
    pass.setBindGroup(planes ? 1 : 0, group);
    pass.dispatchWorkgroups(Math.ceil(width/8), Math.ceil(height/8));
    pass.end();
    encoder.copyTextureToBuffer({texture}, {buffer, bytesPerRow:pitch, rowsPerImage:height}, size);
    device.queue.submit([encoder.finish()]);
    await device.queue.onSubmittedWorkDone();
    await buffer.mapAsync(GPUMapMode.READ);
    const mapped = new Uint8Array(buffer.getMappedRange());
    const packet = new Uint8Array(initial.length);
    for (let i = 0; i < height * layers; ++i) packet.set(mapped.subarray(i*pitch, i*pitch+row), i*row);
    buffer.unmap();
    return packet;
  } finally { buffer.destroy(); texture.destroy(); }
}

export async function capture() {
  const adapter = await navigator.gpu.requestAdapter();
  if (!adapter) throw Error('WebGPU adapter unavailable');
  const device = await adapter.requestDevice();
  const errors = [];
  device.addEventListener('uncapturederror', e => errors.push(e.error.message));
  try {
    device.pushErrorScope('validation');
    const runs = [];
    for (const [name, oracle] of [['neighborhood.wgsl','expected.bin'], ['edited.wgsl','edited.bin'], ['resized.wgsl','expected.bin']]) {
      runs.push(await dispatch(device, name, oracle, 13, 11));
    }
    const cases = new TextDecoder().decode(await bytes('cases.txt')).trim().split('\n');
    for (const [i, line] of cases.entries()) {
      const [width,height] = line.split(' ')[0].split('x').map(Number);
      runs.push(await dispatch(device, 'neighborhood.wgsl', 'expected.bin', width, height, `case-${i}/`));
    }
    const error = await device.popErrorScope();
    if (error || errors.length) throw Error(error?.message ?? errors.join('\n'));
    const {vendor, device:id, architecture, description, isFallbackAdapter} = adapter.info;
    return {vendor,id,architecture,description,isFallbackAdapter,runs};
  } finally { device.destroy(); }
}
