// Browser transport for the scalar Tower fixture's two source chains and two guarded outputs.
async function bytes(url) {
  const response = await fetch(url);
  if (!response.ok) throw Error(`${response.status} ${url}`);
  return new Uint8Array(await response.arrayBuffer());
}

async function replay(device, pipeline, id, mip) {
  const [input, state, expected] = await Promise.all(['upload', 'state', 'expected'].map(name => bytes(`${id}/${name}.bin`)));
  const textures = [], views = [], copies = [], owned = [];
  const width = [38, 38, 9, 10], height = [30, 30, 7, 8], layers = 3;
  try {
    let offset = 0;
    for (let i = 0; i < width.length; i++) {
      const sampled = i < 2, levels = sampled ? 2 : 1;
      const texture = device.createTexture({size:[width[i],height[i],layers], mipLevelCount:levels, format:'rgba16float',
        usage:GPUTextureUsage.COPY_DST | (sampled ? GPUTextureUsage.TEXTURE_BINDING : GPUTextureUsage.STORAGE_BINDING | GPUTextureUsage.COPY_SRC)});
      textures.push(texture); owned.push(texture);
      for (let m = 0; m < levels; m++) {
        const w = width[i] >> m, h = height[i] >> m;
        device.queue.writeTexture({texture, mipLevel:m}, input, {offset, bytesPerRow:w*8, rowsPerImage:h}, [w,h,layers]);
        offset += w * h * layers * 8;
      }
      views.push(texture.createView({dimension:'2d-array', baseMipLevel:sampled ? mip : 0, mipLevelCount:1}));
    }
    if (offset !== input.length) throw Error('Incomplete atlas upload');
    const tree = device.createBuffer({size:state.length, usage:GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_DST});
    owned.push(tree); device.queue.writeBuffer(tree, 0, state);
    const entries = [[{binding:24,resource:{buffer:tree}},{binding:900,resource:views[0]},{binding:932,resource:views[1]}],
      [{binding:4,resource:views[2]},{binding:6,resource:views[3]}]];
    const encoder = device.createCommandEncoder();
    const pass = encoder.beginComputePass();
    pass.setPipeline(pipeline);
    entries.forEach((entries, i) => pass.setBindGroup(i, device.createBindGroup({layout:pipeline.getBindGroupLayout(i), entries})));
    pass.dispatchWorkgroups(2,1,layers); pass.end();
    for (let i = 2; i < 4; i++) {
      const pitch = Math.ceil(width[i]*8/256)*256;
      const buffer = device.createBuffer({size:pitch*height[i]*layers, usage:GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST});
      owned.push(buffer); copies.push({buffer,pitch,i});
      encoder.copyTextureToBuffer({texture:textures[i]}, {buffer, bytesPerRow:pitch, rowsPerImage:height[i]}, [width[i],height[i],layers]);
    }
    device.queue.submit([encoder.finish()]);
    await device.queue.onSubmittedWorkDone();
    const result = new Uint8Array(expected.length);
    offset = 0;
    for (const {buffer,pitch,i} of copies) {
      await buffer.mapAsync(GPUMapMode.READ);
      const data = new Uint8Array(buffer.getMappedRange());
      for (let row = 0; row < layers*height[i]; row++) {
        result.set(data.subarray(row*pitch,row*pitch+width[i]*8), offset);
        offset += width[i]*8;
      }
      buffer.unmap();
    }
    const mismatch = result.findIndex((v,i) => v !== expected[i]);
    if (offset !== expected.length || mismatch !== -1) throw Error(`case ${id} mismatch at byte ${mismatch}`);
    const hash = new Uint8Array(await crypto.subtle.digest('SHA-256', result));
    return {id, completed:true, bytes:offset, sha256:Array.from(hash,v=>v.toString(16).padStart(2,'0')).join('')};
  } finally { for (const item of owned.reverse()) item.destroy(); }
}

export async function capture() {
  const adapter = await navigator.gpu.requestAdapter();
  if (!adapter || adapter.info.isFallbackAdapter !== false) throw Error('Physical WebGPU adapter required');
  const device = await adapter.requestDevice();
  try {
    device.pushErrorScope('validation');
    const module = device.createShaderModule({code:new TextDecoder().decode(await bytes('atlas.wgsl'))});
    const info = await module.getCompilationInfo();
    if (info.messages.some(m => m.type === 'error')) throw Error(info.messages.map(m => m.message).join('\n'));
    const pipeline = await device.createComputePipelineAsync({layout:'auto',compute:{module,entryPoint:'main'}});
    const cases = [];
    for (const [i,mip] of [[0,1],[1,0],[2,1],[3,0]]) cases.push(await replay(device,pipeline,i,mip));
    const error = await device.popErrorScope();
    if (error) throw Error(error.message);
    const {vendor, architecture, description, device:id, driver, backend, isFallbackAdapter} = adapter.info;
    return {vendor, architecture, description, id, driver, backend, isFallbackAdapter, cases};
  } finally { device.destroy(); }
}
