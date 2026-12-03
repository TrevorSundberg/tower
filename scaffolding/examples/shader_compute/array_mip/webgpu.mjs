// Device transport. The Tower CPU fixture supplies the upload and expected bytes.
async function file(path) {
  const response = await fetch(path);
  if (!response.ok) throw Error(`${path}: ${response.status}`);
  return new Uint8Array(await response.arrayBuffer());
}

async function digest(bytes) {
  return Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256', bytes)),
    b => b.toString(16).padStart(2, '0')).join('');
}

async function replay(device, pipeline, variant, width, height, levels, saveReadback) {
  const layers = 5, pixelBytes = 16;
  const [initial, expected] = await Promise.all(['initial', 'expected'].map(
    name => file(`${variant}/${name}.bin`)));
  const texture = device.createTexture({size: [width,height,layers], format: 'rgba32float', mipLevelCount: levels,
    usage: GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.STORAGE_BINDING | GPUTextureUsage.COPY_DST | GPUTextureUsage.COPY_SRC});
  const outputs = [], views = [];
  try {
    let offset = 0;
    for (let level = 0; level < levels; ++level) {
      const w = width >> level, h = height >> level, pitch = w * pixelBytes;
      device.queue.writeTexture({texture, mipLevel: level}, initial,
        {offset, bytesPerRow: pitch, rowsPerImage: h}, [w,h,layers]);
      views.push(texture.createView({dimension: '2d-array', baseMipLevel: level, mipLevelCount: 1}));
      offset += pitch * h * layers;
    }
    if (offset !== expected.length || offset !== initial.length) throw Error('fixture size');
    const encoder = device.createCommandEncoder();
    for (let level = 1; level < levels; ++level) {
      const group = device.createBindGroup({layout: pipeline.getBindGroupLayout(0), entries: [
        {binding: 740, resource: views[level-1]}, {binding: 21, resource: views[level]}]});
      const pass = encoder.beginComputePass();
      pass.setPipeline(pipeline);
      pass.setBindGroup(0, group);
      pass.dispatchWorkgroups(Math.ceil((width >> level)/8), Math.ceil((height >> level)/8), layers);
      pass.end();
    }
    for (let level = 0; level < levels; ++level) {
      const w = width >> level, h = height >> level, pitch = Math.ceil(w * pixelBytes / 256) * 256;
      const buffer = device.createBuffer({size: pitch*h*layers, usage: GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST, mappedAtCreation: true});
      new Uint8Array(buffer.getMappedRange()).fill(0xa5);
      buffer.unmap();
      outputs.push({buffer,w,h,pitch});
      encoder.copyTextureToBuffer({texture, mipLevel: level}, {buffer, bytesPerRow: pitch, rowsPerImage: h}, [w,h,layers]);
    }
    device.queue.submit([encoder.finish()]);
    await device.queue.onSubmittedWorkDone();
    const receipts = [];
    const chain = saveReadback && new Uint8Array(expected.length);
    offset = 0;
    for (const [level,{buffer,w,h,pitch}] of outputs.entries()) {
      await buffer.mapAsync(GPUMapMode.READ);
      const mapped = new Uint8Array(buffer.getMappedRange());
      const packed = new Uint8Array(w*h*layers*pixelBytes);
      for (let row = 0; row < h*layers; ++row) {
        packed.set(mapped.subarray(row*pitch, row*pitch+w*pixelBytes), row*w*pixelBytes);
        if (mapped.subarray(row*pitch+w*pixelBytes, (row+1)*pitch).some(b => b !== 0xa5)) {
          throw Error(`case ${variant} level ${level} copy padding changed on row ${row}`);
        }
      }
      buffer.unmap();
      const different = packed.findIndex((b,i) => b !== expected[offset+i]);
      if (different >= 0) throw Error(`case ${variant} level ${level} byte ${different}: ${packed[different]} expected ${expected[offset+different]}`);
      if (chain) chain.set(packed, offset);
      offset += packed.length;
      receipts.push({level, w, h, layers, bytes: packed.length, sha256: await digest(packed),
        guardSha256: await digest(packed.subarray((layers-1)*w*h*pixelBytes)),
        paddingBytes: (pitch-w*pixelBytes)*h*layers,
        firstRed: new DataView(packed.buffer).getUint32(0,true).toString(16)});
    }
    if (chain) await saveReadback(variant, chain);
    return receipts;
  } finally { for (const {buffer} of outputs) buffer.destroy(); texture.destroy(); }
}

async function replayCases(device, module, saveReadback) {
  const group = device.createBindGroupLayout({entries: [
    {binding:740, visibility:GPUShaderStage.COMPUTE, texture:{sampleType:'unfilterable-float', viewDimension:'2d-array'}},
    {binding:21, visibility:GPUShaderStage.COMPUTE, storageTexture:{access:'write-only',format:'rgba32float',viewDimension:'2d-array'}}]});
  const pipeline = await device.createComputePipelineAsync({layout:device.createPipelineLayout({bindGroupLayouts:[group]}),
    compute:{module,entryPoint:'main'}});
  const cases = [];
  for (const [i,w,h,n] of [[0,128,128,8],[1,128,128,8],[2,19,15,2]]) cases.push(await replay(device,pipeline,i,w,h,n,saveReadback));
  return cases;
}

export async function capture({createModule, saveReadback, moduleOnly = false} = {}) {
  const adapter = await navigator.gpu.requestAdapter();
  if (!adapter) throw Error('WebGPU adapter unavailable');
  if (createModule && adapter.info.isFallbackAdapter !== false) throw Error('Physical WebGPU adapter required');
  const device = await adapter.requestDevice();
  const errors = [];
  device.addEventListener('uncapturederror', event => errors.push(event.error.message));
  try {
    device.pushErrorScope('validation');
    const {module, code} = createModule ? await createModule(device) : await standaloneModule(device);
    const info = await module.getCompilationInfo();
    for (const m of info.messages) if (m.type === 'error') throw Error(m.message);
    const cases = moduleOnly ? [] : await replayCases(device, module, saveReadback);
    const validation = await device.popErrorScope();
    if (validation || errors.length) throw Error(validation?.message ?? errors.join('\n'));
    const {vendor, architecture, description, device: id, driver, backend, isFallbackAdapter} = adapter.info;
    return {vendor, architecture, description, id, driver, backend, isFallbackAdapter, shader:await digest(code),
      completed:!moduleOnly, validationErrors:errors.length, cases};
  } finally { device.destroy(); }
}

async function standaloneModule(device) {
  const code = await file('reduce.wgsl');
  return {module: device.createShaderModule({code: new TextDecoder().decode(code)}), code};
}
