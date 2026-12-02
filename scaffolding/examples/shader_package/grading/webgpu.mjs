// Device boundary. Run with the selected WGSL, target receipts and LUT on one origin.
export async function capture() {
  const adapter = await navigator.gpu.requestAdapter({powerPreference:'high-performance'});
  if (!adapter || adapter.info.isFallbackAdapter !== false) throw Error('A hardware WebGPU adapter is required');
  const device = await adapter.requestDevice();
  const report = {adapter:{}, rows:[]};
  for (const key of ['vendor','architecture','device','description','backend','driver','isFallbackAdapter'])
    report.adapter[key] = adapter.info[key];
  async function bytes(path) {
    const response = await fetch(path, {cache:'no-store'});
    if (!response.ok) throw Error(path+' '+response.status);
    return response.arrayBuffer();
  }
  async function digest(data) {
    return Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256', data)), v => v.toString(16).padStart(2,'0')).join('');
  }
  async function module(name) {
    const data = await bytes(name+'.wgsl');
    const sha = await digest(data);
    const receipt = new TextDecoder().decode(await bytes(name+'.wgsl.manifest'));
    if (!receipt.split('\n').includes('sha256='+sha)) throw Error('module digest '+name);
    const gpu = device.createShaderModule({label:name, code:new TextDecoder().decode(data)});
    const errors = (await gpu.getCompilationInfo()).messages.filter(m=>m.type === 'error');
    if (errors.length) throw Error(errors.map(m=>m.message).join('\n'));
    return {gpu,sha};
  }
  try {
    const vertex = await module('vertex');
    for (const name of ['grade','edited','alpha']) {
      const edit = name === 'edited';
      const fragment = await module(edit ? 'edited' : 'grade');
      const data = await bytes(name === 'alpha' ? 'alpha.bin' : 'lut.bin');
      const lutSha = await digest(data);
      const volume = device.createTexture({size:[32,32,32], dimension:'3d', format:'rgba16float',
        usage:GPUTextureUsage.COPY_DST|GPUTextureUsage.TEXTURE_BINDING});
      device.queue.writeTexture({texture:volume}, data, {bytesPerRow:256,rowsPerImage:32}, [32,32,32]);
      const view = volume.createView();
      for (const filter of ['linear','nearest']) {
        const sampler = device.createSampler({addressModeU:'clamp-to-edge',addressModeV:'clamp-to-edge',addressModeW:'clamp-to-edge',
          magFilter:filter,minFilter:filter,mipmapFilter:filter,lodMinClamp:0,lodMaxClamp:0});
        for (const format of ['rgba32float','rgba8unorm-srgb']) {
          device.pushErrorScope('validation');
          const pipeline = await device.createRenderPipelineAsync({layout:'auto',
            vertex:{module:vertex.gpu,entryPoint:'main'},fragment:{module:fragment.gpu,entryPoint:'main',targets:[{format}]}});
          const imageSlot = edit ? 17 : 298, samplerSlot = edit ? 3 : 806;
          const group = device.createBindGroup({layout:pipeline.getBindGroupLayout(0), entries:[
            {binding:imageSlot,resource:view},{binding:samplerSlot,resource:sampler}]});
          const target = device.createTexture({size:[1,1],format,usage:GPUTextureUsage.RENDER_ATTACHMENT|GPUTextureUsage.COPY_SRC});
          const buffer = device.createBuffer({size:256,usage:GPUBufferUsage.MAP_READ|GPUBufferUsage.COPY_DST});
          const commands = device.createCommandEncoder();
          const pass = commands.beginRenderPass({colorAttachments:[{view:target.createView(),loadOp:'clear',storeOp:'store',clearValue:[0,0,0,0]}]});
          pass.setPipeline(pipeline); pass.setBindGroup(0,group); pass.draw(3); pass.end();
          commands.copyTextureToBuffer({texture:target},{buffer,bytesPerRow:256},[1,1,1]);
          device.queue.submit([commands.finish()]);
          await device.queue.onSubmittedWorkDone();
          await buffer.mapAsync(GPUMapMode.READ);
          const size = format === 'rgba32float' ? 16 : 4;
          const mapped = Array.from(new Uint8Array(buffer.getMappedRange(0,size)));
          buffer.unmap(); buffer.destroy(); target.destroy();
          const error = await device.popErrorScope();
          if (error) throw Error(error.message);
          report.rows.push({name,filter,format,imageSlot,samplerSlot,group:0,vertex:vertex.sha,fragment:fragment.sha,
            lutSha,completed:true,bytes:mapped});
        }
      }
      volume.destroy();
    }
    return report;
  } finally { device.destroy(); }
}
