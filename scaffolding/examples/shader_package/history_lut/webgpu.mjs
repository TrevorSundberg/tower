// Browser boundary for the offscreen presentation check. Read back the
// attachment on the queue that owns the two histories and the one LUT upload.
export async function capture(mode = false) {
  const frames = mode === true, camera = mode === 'camera';
  const adapter = await navigator.gpu.requestAdapter({powerPreference:'high-performance'});
  if (!adapter || adapter.info.isFallbackAdapter !== false) throw Error('hardware adapter required');
  const device = await adapter.requestDevice();
  const report = {adapter:{}, rows:[], uploads:[], modules:{}};
  for (const key of ['vendor','architecture','device','description','backend','driver','isFallbackAdapter'])
    report.adapter[key] = adapter.info[key];
  async function bytes(path) {
    const response = await fetch(path,{cache:'no-store'});
    if (!response.ok) throw Error(path+' '+response.status);
    return response.arrayBuffer();
  }
  async function digest(data) {
    return Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',data)), x=>x.toString(16).padStart(2,'0')).join('');
  }
  async function module(name) {
    const data = await bytes((name.startsWith('probeControl')?'probe':name==='editControl'?'control':name)+'.wgsl');
    let code = new TextDecoder().decode(data);
    const hash = await digest(data);
    if (name==='control' || name==='editControl') {
      if (hash!=='5945314baf46b4ecf5bcd6dd1aab4d26f594cac61ab04da537cf4b37c47f744e') throw Error('Draw control hash');
      if (name==='editControl') {
        // Remove only the texel-center mapping around Draw's bounded LogC expression.
        const edited = code.replace('(((clamp(', 'clamp(').replace(' * (_e83 - vec3<f32>(1f, 1f, 1f))) + vec3<f32>(0.5f, 0.5f, 0.5f)) / _e83)', '');
        if (edited===code) throw Error('control edit did not match');
        code=edited;
      }
    } else if (name.startsWith('probeControl')) {
      if (hash !== 'b0951376502937be981319c51653a5f0f4e15ce886c16e77e56313e81ff0c67a') throw Error('PR 81 probe hash');
      // Keep the independent vector arithmetic and suppress only the debug output.
      code = code.split('\n').filter(line => !line.startsWith('@group(2)') && !line.trimStart().startsWith('probe[')).join('\n');
    } else {
      const receipt = new TextDecoder().decode(await bytes(name+'.wgsl.manifest'));
      if (!receipt.split('\n').includes('sha256='+hash)) throw Error('module digest '+name);
    }
    const result = device.createShaderModule({label:name,code});
    const errors = (await result.getCompilationInfo()).messages.filter(m=>m.type==='error');
    if (errors.length) throw Error(errors.map(e=>e.message).join('\n'));
    report.modules[name]=await digest(new TextEncoder().encode(code));
    return result;
  }
  const queue = device.queue;
  try {
    device.pushErrorScope('validation');
    const vertex = await module('vertex');
    const lut = await bytes('lut.bin');
    const lutHash = await digest(lut);
    if (lutHash!=='614c7033034d8832e88022b6f9041adaf03aa6d15a2947b85101fc5d7c6f26b3') throw Error('LUT digest');
    const volume = device.createTexture({size:[32,32,32],dimension:'3d',format:'rgba16float',usage:GPUTextureUsage.COPY_DST|GPUTextureUsage.TEXTURE_BINDING});
    queue.writeTexture({texture:volume},lut,{bytesPerRow:256,rowsPerImage:32},[32,32,32]);
    report.uploads.push({name:'lut',hash:lutHash,bytes:lut.byteLength});
    const view = volume.createView();
    const histories=[], textures=[];
    for (const name of ['even','odd']) {
      const data = await bytes(name+'.bin');
      if (camera) new Float16Array(data).set([-0.5,0.25,2,8156],4);
      const texture = device.createTexture({label:name,size:[3,1],format:'rgba16float',usage:GPUTextureUsage.COPY_DST|GPUTextureUsage.COPY_SRC|GPUTextureUsage.STORAGE_BINDING});
      queue.writeTexture({texture},data,{bytesPerRow:data.byteLength},[3,1]);
      textures.push(texture); histories.push(texture.createView());
      report.uploads.push({name,hash:await digest(data),bytes:data.byteLength});
    }
    const offset = camera ? 256 : 0;
    const frameSize = offset+256;
    const frame = device.createBuffer({size:frameSize,usage:GPUBufferUsage.UNIFORM|GPUBufferUsage.COPY_DST|GPUBufferUsage.COPY_SRC});
    const inputs = frames ? await Promise.all(['zero.bin','bias.bin'].map(bytes)) : [null];
    const swapped = frames && await bytes('bias_swapped.bin');
    let mirror, cpu, framePtr;
    const gradedFlags = 0x104d2;
    // The middle pair straddles the unsigned threshold by one. The final
    // raw case sets only the other shipping raw-mask bit alongside HUD bypass.
    const expectedFlags = [gradedFlags,gradedFlags,0x80040000,0x8003ffff,0x900104d2,gradedFlags];
    const wordUpdates = [[376,0xf0045678],...expectedFlags.slice(2).map(flags=>[380,flags])];
    if (camera) {
      mirror = new Uint8Array(frameSize);
      const {instance} = await WebAssembly.instantiate(await bytes('camera_frame.wasm'),{tower:{trap(){throw Error('CPU camera read trapped');}}});
      cpu = instance.exports;
      cpu.tower_main();
      framePtr = cpu.memory.grow(1)*65536;
      report.camera={offset,size:128,words:[],pipelines:[]};
      for (const probe of ['nested','slot_lane']) {
        await device.createRenderPipelineAsync({layout:'auto',vertex:{module:vertex},
          fragment:{module:await module(probe),targets:[{format:'rgba32float'}]}});
      }
    }
    if (frames) queue.writeBuffer(frame,128,new Uint8Array(128).fill(0xa5));
    const variants = camera ? ['control','camera'] :
      frames ? ['probeControl','probeControlSwapped','frame','swapped'] : ['control','present','edit','editControl','restored'];
    for (const name of variants) {
      const fragment = await module(name);
      for (const format of ['rgba32float','rgba8unorm-srgb']) {
        const pipeline = await device.createRenderPipelineAsync({layout:'auto',vertex:{module:vertex,entryPoint:'main'},
          fragment:{module:fragment,entryPoint:'main',targets:[{format}]}});
        if (camera) report.camera.pipelines.push({name,format});
        const target = device.createTexture({size:[3,1],format,usage:GPUTextureUsage.COPY_SRC|GPUTextureUsage.RENDER_ATTACHMENT});
        const buffer = device.createBuffer({size:256,usage:GPUBufferUsage.MAP_READ|GPUBufferUsage.COPY_DST});
        const layout = pipeline.getBindGroupLayout(1);
        if ((name==='present' || name==='frame' || name==='camera') && !report.invalidBinding) {
          device.pushErrorScope('validation');
          device.createBindGroup({layout, entries:[{binding:4,resource:view}]});
          const mismatch = await device.popErrorScope();
          if (!mismatch || !/dimension|storage/i.test(mismatch.message)) throw Error('missing storage binding diagnostic');
          report.invalidBinding=mismatch.message;
        }
        for (const filter of ['nearest','linear']) {
          const sampler=device.createSampler({minFilter:filter,magFilter:filter});
          const entries=[{binding:298,resource:view},{binding:806,resource:sampler}];
          if (frames || camera || name==='control' || name==='editControl') entries.push({binding:name==='swapped'?19:30,resource:{buffer:frame,offset,size:128}});
          const group=device.createBindGroup({layout:pipeline.getBindGroupLayout(0), entries});
          const steps = camera ? 1+wordUpdates.length : inputs.length;
          for (let update=0;update<steps;update++) {
            const input=inputs[update];
            if (camera) {
              const view=new DataView(mirror.buffer);
              if (update===0) {
                mirror.fill(0xa5);
                mirror.fill(0,offset,offset+128);
                view.setUint32(124,0xe0047654,true);
                view.setUint32(376,0x1234,true);
                view.setUint32(380,gradedFlags,true);
                queue.writeBuffer(frame,0,mirror);
              } else {
                const [at,value]=wordUpdates[update-1];
                view.setUint32(at,value,true);
                queue.writeBuffer(frame,at,mirror.subarray(at,at+4));
              }
              new Uint8Array(cpu.memory.buffer,framePtr,frameSize).set(mirror);
              const flags=cpu.camera_flags(framePtr+offset)>>>0;
              if (flags!==expectedFlags[update]) throw Error('CPU frame.info[3] mismatch');
              report.camera.words.push({name,format,filter,update,flags,neighbor:view.getUint32(376,true),decoy:view.getUint32(124,true)});
            } else if (input) {
              if (input.byteLength !== 128) throw Error('Wrong frame size');
              queue.writeBuffer(frame,0,name==='probeControlSwapped' && update ? swapped : input);
            }
            for (const [parity,history] of histories.entries()) {
              const read=device.createBindGroup({layout,entries:[{binding:4,resource:history}]});
              const cmd=device.createCommandEncoder();
              const pass=cmd.beginRenderPass({colorAttachments:[{view:target.createView(),loadOp:'clear',storeOp:'store',clearValue:[0,0,0,0]}]});
              pass.setPipeline(pipeline); pass.setBindGroup(0,group); pass.setBindGroup(1,read); pass.draw(3); pass.end();
              cmd.copyTextureToBuffer({texture:target},{buffer,bytesPerRow:256},[3,1]);
              queue.submit([cmd.finish()]);
              await queue.onSubmittedWorkDone();
              await buffer.mapAsync(GPUMapMode.READ);
              const size = 3*4*(format==='rgba32float'?4:1);
              const data = Array.from(new Uint8Array(buffer.getMappedRange(0,size)));
              buffer.unmap();
              report.rows.push({name,format,filter,parity,update,completed:true,bytes:data});
            }
          }
        }
        buffer.destroy(); target.destroy();
      }
    }
    if (frames || camera) {
      const copy=device.createBuffer({size:frameSize,usage:GPUBufferUsage.MAP_READ|GPUBufferUsage.COPY_DST});
      const cmd=device.createCommandEncoder();
      cmd.copyBufferToBuffer(frame,0,copy,0,frameSize);
      queue.submit([cmd.finish()]);
      await queue.onSubmittedWorkDone();
      await copy.mapAsync(GPUMapMode.READ);
      const mapped=new Uint8Array(copy.getMappedRange());
      const intact=camera ? mapped.every((v,i)=>v===mirror[i]) :
        mapped.slice(128).every(v=>v===0xa5) && mapped.slice(0,128).every((v,i)=>v===new Uint8Array(inputs[1])[i]);
      if (!intact)
        throw Error('Bound range or guard changed');
      report.uniform=[...mapped];
      copy.unmap(); copy.destroy();
    }
    report.histories=[];
    for (const texture of textures) {
      const buffer=device.createBuffer({size:256,usage:GPUBufferUsage.MAP_READ|GPUBufferUsage.COPY_DST});
      const cmd=device.createCommandEncoder();
      cmd.copyTextureToBuffer({texture},{buffer,bytesPerRow:256},[3,1]);
      queue.submit([cmd.finish()]);
      await queue.onSubmittedWorkDone();
      await buffer.mapAsync(GPUMapMode.READ);
      report.histories.push(Array.from(new Uint8Array(buffer.getMappedRange(0,24))));
      buffer.unmap(); buffer.destroy();
    }
    const error = await device.popErrorScope();
    if (error) throw Error(error.message);
    return report;
  } finally {device.destroy();}
}
