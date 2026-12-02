// Run in a fresh document. Observe WebIDL identity across the guest boundary.
import {openBorrowedGraphics} from '../../../playground/src/graphics-imports.mjs';

function check(value,message) { if (!value) throw Error(message); }
function same(actual,expected,message) {
  check(JSON.stringify(actual) === JSON.stringify(expected),message+' '+JSON.stringify(actual));
}
export async function checkCallerIndexed(wasmUrl, vertexUrl = '/vertex.wgsl', edited = false) {
  const adapter = await navigator.gpu.requestAdapter();
  check(adapter && !adapter.info.isFallbackAdapter,'Hardware WebGPU adapter required');
  const device = await adapter.requestDevice(), queue = device.queue;
  const program = await WebAssembly.compileStreaming(fetch(wasmUrl));
  const code = await (await fetch(new URL('caller_indexed.wgsl',import.meta.url))).text();
  const candidate = await (await fetch(vertexUrl)).text();
  const sha256 = async text => Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(text))),
    b => b.toString(16).padStart(2,'0')).join('');
  const vertexHash = await sha256(candidate), fragmentHash = await sha256(code);
  const module = device.createShaderModule({code});
  const direct = await device.createRenderPipelineAsync({layout:'auto',
    vertex:{module,entryPoint:'vertex_main'}, fragment:{module,entryPoint:'fragment_main',targets:[{format:'rgba8unorm-srgb'}]},
    primitive:{topology:'triangle-list'}});
  const lut = device.createTexture({dimension:'3d',size:[1,1,1],format:'rgba8unorm',usage:GPUTextureUsage.COPY_DST|GPUTextureUsage.TEXTURE_BINDING});
  queue.writeTexture({texture:lut},new Uint8Array([255,0,0,255]),{},[1,1,1]);
  const lutView = lut.createView(), sampler = device.createSampler();
  // WebGPU zero-initializes this synthetic history.
  const history = device.createTexture({size:[1,1],format:'rgba16float',usage:GPUTextureUsage.STORAGE_BINDING});
  const historyView = history.createView();
  const canvas = new OffscreenCanvas(3,1), context = canvas.getContext('webgpu');
  context.configure({device,format:'rgba8unorm',viewFormats:['rgba8unorm-srgb'],
    usage:GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC,alphaMode:'opaque'});
  const ids = new WeakMap(), undo = [], events = [];
  let serial = 0;
  function id(obj) { if (!ids.has(obj)) ids.set(obj,++serial); return ids.get(obj); }
  function observe(type,name,fields) {
    const proto = type.prototype, method = proto[name];
    proto[name] = function(...args) {
      const result = method.apply(this,args);
      events.push({name,receiver:id(this),...fields(args,result)});
      return result;
    };
    undo.push(() => { proto[name] = method; });
  }
  const sources = new WeakMap();
  observe(GPUDevice,'createShaderModule',([d],m) => {
    sources.set(m,d.code);
    return {module:id(m)};
  });
  observe(GPUDevice,'createRenderPipeline',([d],p) => {
    check(sources.get(d.vertex.module) === candidate,'selected vertex differs from compiled artifact');
    check(sources.get(d.fragment.module) === code,'selected fragment differs from frozen reference');
    return {pipeline:id(p),vertex:id(d.vertex.module),fragment:id(d.fragment.module),
      vertexEntry:d.vertex.entryPoint,fragmentEntry:d.fragment.entryPoint,vertexHash,fragmentHash};
  });
  observe(GPURenderPassEncoder,'setPipeline',([p]) => ({pipeline:id(p)}));
  observe(GPUCommandEncoder,'beginRenderPass',([d],p) => ({pass:id(p),view:id(d.colorAttachments[0].view),load:d.colorAttachments[0].loadOp}));
  observe(GPURenderPassEncoder,'setIndexBuffer',([b,format,offset,size]) => ({buffer:id(b),format,offset,size}));
  observe(GPURenderPassEncoder,'setBindGroup',([index,g]) => ({index,group:id(g)}));
  observe(GPURenderPassEncoder,'drawIndexedIndirect',([b,offset]) => ({buffer:id(b),offset}));
  observe(GPURenderPassEncoder,'end',() => ({}));
  observe(GPUCommandEncoder,'copyTextureToBuffer',([s,d]) => ({texture:id(s.texture),to:id(d.buffer)}));
  observe(GPUCommandEncoder,'copyBufferToBuffer',([b,offset,d,to,size]) => ({buffer:id(b),offset,to:id(d),size}));
  observe(GPUCommandEncoder,'finish',(_,cmd) => ({command:id(cmd)}));
  observe(GPUQueue,'submit',([cmds]) => ({commands:cmds.map(id)}));
  const wait = GPUQueue.prototype.onSubmittedWorkDone;
  GPUQueue.prototype.onSubmittedWorkDone = function() {
    return wait.call(this).then(() => { events.push({name:'completed',receiver:id(this)}); });
  };
  undo.push(() => { GPUQueue.prototype.onSubmittedWorkDone = wait; });
  observe(GPUBuffer,'destroy',() => ({}));
  observe(GPUDevice,'createBindGroup',([d],g) => ({group:id(g),
    entries:d.entries.map(e => [e.binding,id(e.resource.buffer ?? e.resource)])}));
  const runs = [];
  const baseOffsets = [0];
  if (device.limits.maxBufferSize >= 126641384) baseOffsets.push(126641344);
  try {
    for (const base of baseOffsets) {
      const commands = device.createBuffer({size:base+40,usage:GPUBufferUsage.INDIRECT | GPUBufferUsage.COPY_DST | GPUBufferUsage.COPY_SRC});
      const index = device.createBuffer({size:16,usage:GPUBufferUsage.INDEX | GPUBufferUsage.COPY_DST});
      for (const mode of (edited ? ['edit'] : ['direct','guest','wrong','directHigh','guestHigh'])) {
        const high = mode.endsWith('High');
        device.pushErrorScope('validation');
        const session = await openBorrowedGraphics(device,[{path:'caller_indexed.wgsl',wgsl:code}]);
        let guest;
        const memory = () => new Uint8Array(guest.memory.buffer);
        const env = Object.fromEntries(Object.entries(session.imports).map(([name,method]) =>
          [name,method.wasm ?? ((...args) => method({memory},...args))]));
        guest = (await WebAssembly.instantiate(program,{env,tower:{trap:() => { throw Error('Tower fixture trapped'); }}})).exports;
        guest.tower_main();
        const argumentsCopy = memory().slice(guest.argument_data(),guest.argument_data()+40);
        if (high) new DataView(argumentsCopy.buffer).setInt32(12,65536,true);
        queue.writeBuffer(commands,base,argumentsCopy);
        queue.writeBuffer(index,0,memory().slice(guest.index_data(),guest.index_data()+16));
        const dst = device.createBuffer({size:296,usage:GPUBufferUsage.COPY_DST|GPUBufferUsage.MAP_READ});
        const start = events.length;
        const texture = context.getCurrentTexture(), view = texture.createView({format:'rgba8unorm-srgb'});
        const encoder = device.createCommandEncoder();
        const producer = encoder.beginRenderPass({colorAttachments:[{view,loadOp:'clear',storeOp:'store',clearValue:[0,0,1,1]}]});
        producer.end();
        let lease, uniform;
        if (mode.startsWith('direct')) {
          uniform = device.createBuffer({size:16,usage:GPUBufferUsage.UNIFORM|GPUBufferUsage.COPY_DST});
          queue.writeBuffer(uniform,0,new Float32Array([1,1,1,1]));
          const material = device.createBindGroup({layout:direct.getBindGroupLayout(0),entries:[
            {binding:30,resource:{buffer:uniform}},{binding:298,resource:lutView},{binding:806,resource:sampler}]});
          const images = device.createBindGroup({layout:direct.getBindGroupLayout(1),entries:[{binding:4,resource:historyView}]});
          const pass = encoder.beginRenderPass({colorAttachments:[{view,loadOp:'load',storeOp:'store'}]});
          pass.setPipeline(direct);
          pass.setBindGroup(0,material);
          pass.setBindGroup(1,images);
          pass.setIndexBuffer(index,'uint16',4,12);
          pass.setScissorRect(0,0,1,1);
          pass.drawIndexedIndirect(commands,base);
          pass.setScissorRect(1,0,1,1);
          pass.drawIndexedIndirect(commands,base+20);
          pass.end();
        } else {
          lease = session.openRecording(encoder,view);
          guest.append_indexed(lease.handle,...[index,commands,lutView,sampler,historyView].map(session.borrow),base !== 0,mode === 'wrong');
        }
        // Cancel before finish/submit. The uniform used in the caller's command must survive.
        const drain = session.finish(false);
        encoder.copyTextureToBuffer({texture},{buffer:dst,bytesPerRow:256},[3,1]);
        encoder.copyBufferToBuffer(commands,base,dst,256,40);
        const command = encoder.finish();
        queue.submit([command]);
        await (lease ? lease.submitted() : queue.onSubmittedWorkDone());
        await drain;
        await dst.mapAsync(GPUMapMode.READ);
        const mapped = dst.getMappedRange();
        const pixels = Array.from(new Uint8Array(mapped,0,12));
        const records = Array.from(new Int32Array(mapped,256,10));
        const argumentBytes = Array.from(new Uint8Array(mapped,256,40));
        dst.unmap();
        const error = await device.popErrorScope();
        check(!error,error?.message);
        const log = events.slice(start);
        const calls = name => log.filter(e => e.name === name);
        const passes = calls('beginRenderPass'), finish = calls('finish'), submit = calls('submit');
        same(passes.map(p => [p.receiver,p.view,p.load]),[[id(encoder),id(view),'clear'],[id(encoder),id(view),'load']],'caller pass identity');
        const target = passes[1].pass, ends = calls('end'), draws = calls('drawIndexedIndirect'), binds = calls('setIndexBuffer');
        same(ends.map(e => e.receiver),[id(producer),target],'pass endings');
        same(binds.map(e => [e.receiver,e.buffer,e.format,e.offset,e.size]),[[target,id(index),'uint16',4,12]],'index range');
        same(draws.map(e => [e.receiver,e.buffer,e.offset]),[[target,id(commands),base],[target,id(commands),base+(mode==='wrong'?0:20)]],'indirect range');
        const groups = calls('createBindGroup'), set = calls('setBindGroup');
        same(set.map(e => [e.receiver,e.index,e.group]),[[target,0,groups[0].group],[target,1,groups[1].group]],'pass groups');
        const gain = groups[0].entries[0][1];
        same(groups.map(g => g.entries),[[[30,gain],[298,id(lutView)],[806,id(sampler)]],[[4,id(historyView)]]],'consumer bindings');
        same(finish.map(e => e.receiver),[id(encoder)],'single finish');
        same(submit.map(e => [e.receiver,...e.commands]),[[id(queue),id(command)]],'single submit');
        const copy = calls('copyTextureToBuffer')[0], args = calls('copyBufferToBuffer')[0];
        same([copy.receiver,copy.texture,copy.to,args.receiver,args.buffer,args.offset,args.size],
          [id(encoder),id(texture),id(dst),id(encoder),id(commands),base,40],'caller copies');
        const order = [passes[0],ends[0],passes[1],binds[0],...draws,ends[1],copy,args,finish[0],submit[0]].map(e => log.indexOf(e));
        check(order.every((pos,i) => !i || pos > order[i-1]),'pass order');
        const completed = calls('completed');
        same(completed.map(e => e.receiver),[id(queue)],'caller completion');
        if (lease) {
          same(calls('destroy').map(e => e.receiver),[gain],'retired owned uniform');
          check(log.indexOf(completed[0]) > log.indexOf(submit[0]) &&
            log.indexOf(calls('destroy')[0]) > log.indexOf(completed[0]),'premature uniform retirement');
        }
        if (lease) {
          const [creation] = calls('createShaderModule'), [selection] = calls('createRenderPipeline');
          same([selection.vertex,selection.vertexEntry,selection.fragmentEntry],[creation.module,'vs','fragment_main'],'guest module selection');
          same(calls('setPipeline').map(p => [p.receiver,p.pipeline]),[[target,selection.pipeline]],'guest pipeline bound');
        }
        same(records,[3,1,0,high ? 65536 : 0,0,3,1,3,-3,0],'GPU argument records');
        const blue = edited ? 255 : 0;
        const expected = [high?0:255,high?255:0,blue,255,...(mode==='wrong'?[255,0,0,255]:[0,255,blue,255]),0,0,255,255];
        same(pixels,expected,'mapped canvas');
        if (mode.startsWith('guest')) same(pixels,runs.at(-1).pixels,'same-device control');
        runs.push({base,mode,completed:true,pixels,records,argumentBytes,log});
        uniform?.destroy();
        dst.destroy();
      }
      index.destroy();
      commands.destroy();
    }
    // Drop an unsubmitted encoder with an open pass. Captured guest imports
    // expire during cancellation. Only the caller may acknowledge the discard.
    device.pushErrorScope('validation');
    const abandonStart = events.length;
    const abandoned = await openBorrowedGraphics(device);
    const api = abandoned.imports;
    const encoder = device.createCommandEncoder();
    const lease = abandoned.openRecording(encoder,context.getCurrentTexture().createView({format:'rgba8unorm-srgb'}));
    api.webgpu_device_buffer.wasm(api.browser_device.wasm(),GPUBufferUsage.UNIFORM,16,false);
    const begin = api.webgpu_recording_render.wasm;
    const pass = begin(lease.handle,1,0,0);
    const end = api.webgpu_render_end.wasm;
    const drain = abandoned.finish(false);
    let diagnostic;
    try { end(pass); } catch (error) { diagnostic = error.message; }
    check(diagnostic?.includes('closed'),'captured import remained live');
    await Promise.resolve();
    check(events.slice(abandonStart).every(e => e.name !== 'destroy'),'destroyed before abandonment');
    await lease.abandon();
    await drain;
    const abandonLog = events.slice(abandonStart);
    same(abandonLog.map(e => e.name),['beginRenderPass','end','destroy'],'abandonment cleanup');
    const error = await device.popErrorScope();
    check(!error,error?.message);
    const incompatible = device.createShaderModule({code:candidate.replace('@location(0)', '@location(1)')});
    let mismatch;
    try {
      await device.createRenderPipelineAsync({layout:'auto',vertex:{module:incompatible,entryPoint:'vs'},
        fragment:{module,entryPoint:'fragment_main',targets:[{format:'rgba8unorm-srgb'}]}});
    } catch (error) { mismatch = error.message; }
    check(mismatch && /location|inter.stage/i.test(mismatch),'missing varying mismatch diagnostic');
    return {runs,mismatch,abandonment:{diagnostic,log:abandonLog},maxBufferSize:device.limits.maxBufferSize,adapter:Object.fromEntries(
      ['vendor','architecture','device','description','isFallbackAdapter','backend','driver'].map(k => [k,adapter.info[k]]))};
  } finally {
    undo.reverse().forEach(fn => fn());
    context.unconfigure();
    history.destroy();
    lut.destroy();
    device.destroy();
  }
}
