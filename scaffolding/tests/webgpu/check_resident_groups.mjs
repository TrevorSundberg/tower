// Run in a fresh browser document. Frames use real WebIDL receivers. The
// observer delays each completion notification after its device promise settles.
import {openGraphics} from '../../../playground/src/graphics-imports.mjs';

function requireCheck(ok, message) {
  if (!ok) throw Error(message);
}
const same = (a,b) => a.length === b.length && a.every((v,i) => v === b[i]);

export function observeResidentGroups(pair = false) {
  const ids = new WeakMap(), refs = new Map(), undo = [], releases = [], completions = [];
  const events = [], captures = [], mappings = [];
  const state = {events,captures,mappings,releases,completions,live: id => !!refs.get(id)?.deref(),restore() { undo.reverse().forEach(f => f()); }};
  let serial = 0;
  const id = obj => {
    if (!ids.has(obj)) {
      ids.set(obj,++serial);
      refs.set(serial,new WeakRef(obj));
    }
    return ids.get(obj);
  };
  state.id = id;
  const record = (name, object, fields) => events.push({name,object:id(object),...fields});
  function wrap(type, name, observeResult) {
    const proto = type.prototype, call = proto[name];
    proto[name] = function(...args) {
      const result = call.apply(this,args);
      const done = value => {
        record(name,this,observeResult.call(this,args,value));
        return value;
      };
      return result instanceof Promise ? result.then(done) : done(result);
    };
    undo.push(() => { proto[name] = call; });
  }
  wrap(GPUAdapter,'requestDevice',function(_,device) {
    state.device = device;
    state.queue = id(device.queue);
    state.adapter = Object.fromEntries(['vendor','architecture','device','description','backend','driver','isFallbackAdapter']
      .map(key => [key,this.info[key]]));
    return {device:id(device),queue:state.queue};
  });
  wrap(GPUDevice,'createTexture',([d],texture) => ({id:id(texture),format:d.format,dimension:texture.dimension,size:d.size,usage:d.usage}));
  wrap(GPUTexture,'createView',(_,view) => ({id:id(view)}));
  wrap(GPUDevice,'createBuffer',([d],buffer) => ({id:id(buffer),usage:d.usage,size:d.size}));
  wrap(GPUDevice,'createSampler',([d],sampler) => ({id:id(sampler),descriptor:d}));
  wrap(GPUDevice,'createRenderPipelineAsync',([d],pipeline) => ({id:id(pipeline),format:d.fragment.targets[0].format,
    ...(pair ? {vertex:id(d.vertex.module),fragment:id(d.fragment.module)} : {})}));
  wrap(GPURenderPipeline,'getBindGroupLayout',([index],layout) => ({index,id:id(layout)}));
  wrap(GPUDevice,'createBindGroup',([d],group) => ({id:id(group),layout:id(d.layout),
    entries:d.entries.map(e => ({binding:e.binding,resource:id(e.resource.buffer ?? e.resource),offset:e.resource.offset,size:e.resource.size}))}));
  if (pair) {
    wrap(GPUDevice,'createCommandEncoder',(_,encoder) => ({id:id(encoder)}));
    wrap(GPUDevice,'createComputePipeline',([d],p) => ({id:id(p),module:id(d.compute.module)}));
    wrap(GPUDevice,'createRenderPipeline',([d],p) => ({id:id(p),vertex:id(d.vertex.module),fragment:id(d.fragment.module),format:d.fragment.targets[0].format}));
    wrap(GPUDevice,'createShaderModule',([d],m) => ({id:id(m),label:d.label,code:d.code}));
    wrap(GPUComputePipeline,'getBindGroupLayout',([index],layout) => ({index,id:id(layout)}));
    wrap(GPUCommandEncoder,'beginComputePass',(_,pass) => ({id:id(pass)}));
    wrap(GPUComputePassEncoder,'setPipeline',([p]) => ({pipeline:id(p)}));
    wrap(GPUComputePassEncoder,'setBindGroup',([index,g]) => ({index,group:id(g)}));
    wrap(GPUComputePassEncoder,'dispatchWorkgroups',args => ({args}));
    wrap(GPUComputePassEncoder,'end',() => ({}));
    wrap(GPURenderPassEncoder,'end',() => ({}));
    wrap(GPUQueue,'writeTexture',([dst,data,layout,size]) => {
      state.upload = new Uint8Array(data.buffer,data.byteOffset,data.byteLength).slice();
      return {texture:id(dst.texture),bytes:data.byteLength,layout,size};
    });
    wrap(GPUQueue,'writeBuffer',([buffer,offset,data]) => ({buffer:id(buffer),offset,bytes:data.byteLength}));
    wrap(GPUCommandEncoder,'copyBufferToBuffer',([src,from,dst,to,size]) => ({source:id(src),from,buffer:id(dst),to,size}));
    wrap(GPUDevice,'destroy',() => ({}));
  }
  wrap(GPUCommandEncoder,'copyBufferToTexture',([src,dst,size]) => ({buffer:id(src.buffer),texture:id(dst.texture),origin:dst.origin,size}));
  wrap(GPUCommandEncoder,'beginRenderPass',([d],pass) => ({id:id(pass),view:id(d.colorAttachments[0].view)}));
  wrap(GPURenderPassEncoder,'setPipeline',([p]) => ({pipeline:id(p)}));
  wrap(GPURenderPassEncoder,'setBindGroup',([index,group]) => ({index,group:id(group)}));
  wrap(GPURenderPassEncoder,'draw',args => ({args}));
  wrap(GPUCommandEncoder,'copyTextureToBuffer',([src,dst]) => ({texture:id(src.texture),buffer:id(dst.buffer),pitch:dst.bytesPerRow}));
  wrap(GPUCommandEncoder,'copyTextureToTexture',([src,dst]) => ({texture:id(src.texture),target:id(dst.texture),format:dst.texture.format}));
  wrap(GPUCommandEncoder,'finish',(_,cmd) => ({id:id(cmd)}));
  wrap(GPUQueue,'submit',([cmds]) => ({commands:cmds.map(id)}));
  wrap(GPUTexture,'destroy',() => ({}));
  wrap(GPUBuffer,'destroy',() => ({}));
  wrap(GPUBuffer,'getMappedRange',function(_,bytes) {
    if (this.usage & GPUBufferUsage.MAP_READ) mappings.push({buffer:id(this),bytes:[...new Uint8Array(bytes)]});
    return {};
  });
  wrap(OffscreenCanvas,'transferToImageBitmap',(_,image) => {
    const ctx = new OffscreenCanvas(image.width,image.height).getContext('2d');
    ctx.drawImage(image,0,0);
    captures.push([...ctx.getImageData(0,0,image.width,image.height).data]);
    return {capture:captures.length};
  });
  const wait = GPUQueue.prototype.onSubmittedWorkDone;
  GPUQueue.prototype.onSubmittedWorkDone = function() {
    const completed = wait.call(this);
    if (!state.hold) return pair ? completed.then(() => record('callerCompleted',this,{})) : completed;
    const index = releases.length;
    const gate = new Promise(resolve => releases.push(resolve));
    completions.push(completed.then(() => record('completed',this,{index})));
    return completed.then(() => gate).then(() => record('notified',this,{index}));
  };
  undo.push(() => { GPUQueue.prototype.onSubmittedWorkDone = wait; });
  return state;
}

export async function checkResidentGroups(wasmURL) {
  const paths = [wasmURL,new URL('../../examples/shader_fragment/webgpu/shaders/triangle.wgsl',import.meta.url),
    new URL('resident_groups.wgsl',import.meta.url)];
  const [wasm,vertex,fragment] = await Promise.all(paths.map(async url => {
    const response = await fetch(url);
    if (!response.ok) throw Error(url + ' HTTP ' + response.status);
    return new Uint8Array(await response.arrayBuffer());
  }));
  const features = [...navigator.gpu.wgslLanguageFeatures].sort();
  requireCheck(features.includes('readonly_and_readwrite_storage_textures'),'Missing read-only storage feature');
  const obs = observeResidentGroups(), frames = [];
  const {events,captures,mappings} = obs;
  const named = name => events.filter(e => e.name === name);
  const eventFor = (name,id) => named(name).find(e => e.id === id);
  const destroyed = id => named('destroy').filter(e => e.object === id).length;
  let gpu, guest, finished = false;
  const memory = () => new Uint8Array(guest.memory.buffer);
  const message = p => new TextDecoder().decode(memory().subarray(p,memory().indexOf(0,p)));
  try {
    gpu = await openGraphics([]);
    requireCheck(obs.adapter.isFallbackAdapter === false,'Hardware adapter required');
    const env = Object.fromEntries(Object.entries(gpu.imports).map(([k,f]) => [k,f.wasm ?? ((...args) => f({memory},...args))]));
    guest = (await WebAssembly.instantiate(wasm,{env,tower:{trap(p,offset) { throw Error(message(p)+' at '+offset); }}})).instance.exports;
    guest.tower_main();
    for (const [which,stage] of [[1,vertex],[0,fragment]]) {
      const ptr = guest.mixed_reserve(which,stage.length);
      requireCheck(ptr !== 0,'Could not reserve stage bytes');
      memory().set(stage,ptr);
    }
    guest.groups_start();
    const deadline = performance.now()+10000;
    let status;
    while (!(status = guest.mixed_status())) {
      requireCheck(performance.now() < deadline,'Pipeline creation timed out');
      await new Promise(resolve => setTimeout(resolve,0));
    }
    requireCheck(status === 1,message(guest.mixed_message()));
    const pipeline = named('createRenderPipelineAsync')[0];
    let wrong, validation;
    obs.hold = true;
    for (let i=0; i<4; ++i) {
      if (i === 1) {
        obs.device.pushErrorScope('validation');
        guest.groups_wrong_format();
        validation = (await obs.device.popErrorScope())?.message;
        requireCheck(/CreateBindGroup/i.test(validation) && /binding: 4/.test(validation) &&
          /rgba16float/i.test(validation) && /rgba8unorm/i.test(validation),'Wrong-format control: '+validation);
        wrong = named('createTexture').at(-1).id;
      }
      const first = events.length, edited = i >= 2;
      const p = guest.groups_expected(i%2,edited);
      const expected = [...memory().slice(p,p+32)];
      guest.groups_draw(edited);
      requireCheck(same(captures[i],expected),'Canvas '+i+' expected '+expected+' observed '+captures[i]);
      const calls = name => events.slice(first).filter(e => e.name === name);
      const pass = calls('beginRenderPass')[0], bound = calls('setBindGroup');
      const textures = calls('createTexture'), histories = textures.filter(t => t.format === 'rgba16float');
      const volume = textures.find(t => t.dimension === '3d');
      const textureFor = view => eventFor('createView',view).object;
      const groups = bound.map(b => eventFor('createBindGroup',b.group));
      const [uniform,view,sampler] = groups[0].entries.map(e => e.resource);
      const history = textureFor(groups[1].entries[0].resource);
      requireCheck(pipeline.format === 'rgba8unorm-srgb' && calls('setPipeline').length === 1 &&
        calls('setPipeline')[0].object === pass.id && calls('setPipeline')[0].pipeline === pipeline.id &&
        calls('draw').length === 1 && calls('draw')[0].object === pass.id && same(calls('draw')[0].args,[3,1,0,0]) &&
        bound.every(b => b.object === pass.id) && same(bound.map(b => b.index),[0,1]) &&
        groups.every((g,index) => calls('getBindGroupLayout').some(l => l.index === index && l.object === pipeline.id && l.id === g.layout)) &&
        same(groups[0].entries.map(e => e.binding),[30,298,806]) && same(groups[1].entries.map(e => e.binding),[4]),
        'Unexpected draw or group layout in frame '+i);
      requireCheck(eventFor('createBuffer',uniform).usage & GPUBufferUsage.UNIFORM,'Missing uniform');
      requireCheck(eventFor('createSampler',sampler) && textureFor(view) === volume.id && volume.format === 'rgba8unorm' &&
        histories.length === 2 && histories[0].id !== histories[1].id && history === histories[i%2].id &&
        same(calls('copyBufferToTexture').map(e => e.texture),[histories[0].id,histories[1].id,histories[1].id]),
        'Unexpected volume or history in frame '+i);
      const read = calls('copyTextureToBuffer')[0], present = calls('copyTextureToTexture')[0];
      const target = textureFor(pass.view), submit = calls('submit')[0];
      requireCheck(read.texture === target && read.pitch === 256 && present.texture === target && present.format === 'rgba8unorm' &&
        eventFor('createTexture',target).format === pipeline.format && submit.object === obs.queue &&
        calls('finish')[0].object === pass.object && same(submit.commands,[calls('finish')[0].id]),'Unexpected target or submit');
      frames.push({pass:pass.id,pipeline:pipeline.id,groups:bound.map(b => b.group),uniform,volume:volume.id,view,sampler,
        histories:histories.map(t => t.id),history,read:read.buffer,target,expected});
    }
    obs.hold = false;
    guest.groups_abandon();
    const abandoned = named('createTexture').at(-1).id;
    requireCheck(named('createRenderPipelineAsync').length === 1 && named('submit').length === 4 &&
      obs.completions.length === 4 && captures.length === 4,'Unexpected pipeline, submit or capture count');
    requireCheck(new Set(frames.map(f => f.expected.join(','))).size === 4,'Oracle does not distinguish all input pairs');
    await Promise.all(obs.completions);
    for (const [i,release] of obs.releases.entries()) {
      for (const [j,f] of frames.entries()) {
        const owned = [...f.histories,f.volume,f.uniform];
        if (j === 1) owned.push(wrong);
        if (j >= i) requireCheck([...owned,f.view,f.sampler,...f.groups].every(obs.live),'Frame objects lost before completion notification');
        requireCheck(owned.every(id => destroyed(id) === Number(j<i)) && !destroyed(abandoned),'Retirement before release '+i);
      }
      release();
      await new Promise(resolve => setTimeout(resolve,0));
    }
    requireCheck(destroyed(abandoned) === 0 && frames.every(f => f.histories.every(id => destroyed(id) === 1)),
      'Open and submitted frames retired together');
    finished = true;
    (await gpu.finish(true))?.bitmap.close();
    requireCheck([wrong,abandoned,...frames.flatMap(f => [...f.histories,f.volume,f.uniform])].every(id => destroyed(id) === 1),
      'Expected exactly one destruction per owned resource');
    requireCheck(mappings.length === frames.length,'Missing target readback');
    for (const f of frames) {
      const {bytes} = mappings.find(m => m.buffer === f.read);
      requireCheck(same(f.expected,[...bytes.slice(0,16),...bytes.slice(256,272)]),'Mapped target differs');
    }
    return {adapter:obs.adapter,features,queue:obs.queue,validation,wrong,abandoned,frames,events,mappings,captures};
  } finally {
    obs.hold = false;
    obs.releases.forEach(release => release());
    try { if (gpu && !finished) (await gpu.finish(false))?.bitmap.close(); }
    finally { obs.restore(); }
  }
}
