// Browser-side check transport. Only the two uploads and installed guests
// cross into the page. Node holds the independent references.
import {openBorrowedGraphics} from './graphics-imports.mjs';
import {openScenePlanes} from './scene_planes.mjs';
import {openMip} from './array_mip.mjs';

const levels = [[13,11,5], [6,5,5]];
const prefix = 256, suffix = 32, pitch = 256;

async function direct(session, texture) {
  const planes = await openScenePlanes(session);
  const mip = await openMip(session);
  const view = (dimension, baseMipLevel, baseArrayLayer, arrayLayerCount) =>
    session.borrow(texture.createView({dimension, baseMipLevel, mipLevelCount:1, baseArrayLayer, arrayLayerCount}));
  const [color,depth,target] = [1,3,2].map(z => view('2d',0,z,1));
  const previous = view('2d-array',0,0,5), next = view('2d-array',1,0,5);
  return (encoder, omit) => {
    if (!omit) {
      const scenePass = encoder.beginComputePass();
      planes(scenePass,color,depth,target,13,11);
      scenePass.end();
    }
    const mipPass = encoder.beginComputePass();
    mip.record(mipPass,previous,next,6,5,5);
    mipPass.end();
  };
}

// Correlate native pipeline, bind group and view identities at dispatch.
// Encoders and command buffers share an ID across finish and submit.
function observe(device, texture) {
  const shaders = [], events = [], undo = [];
  const construction = {layouts:0, groups:0};
  const modules = new WeakMap(), pipelines = new WeakMap(), groups = new WeakMap(), views = new WeakMap();
  const ids = new WeakMap(), passes = new WeakMap();
  let next = 0;
  function hook(owner, key, inspect) {
    const original = owner[key], descriptor = Object.getOwnPropertyDescriptor(owner,key);
    owner[key] = function(...args) {
      const result = original.apply(this,args);
      inspect(this,result,...args);
      return result;
    };
    undo.push(() => descriptor ? Object.defineProperty(owner,key,descriptor) : delete owner[key]);
  }
  hook(texture,'createView', (_,view,desc) => views.set(view,{texture:0,...desc}));
  hook(device,'createShaderModule', (_,module,desc) => modules.set(module,shaders.push(desc.code)-1));
  hook(device,'createComputePipelineAsync', (_,request,desc) =>
    request.then(p => pipelines.set(p,modules.get(desc.compute.module))));
  hook(GPUComputePipeline.prototype,'getBindGroupLayout',() => { construction.layouts++; });
  hook(device,'createBindGroup', (_,group,desc) => {
    construction.groups++;
    groups.set(group,desc.entries.map(({binding,resource}) => ({binding,view:views.get(resource)})));
  });
  hook(device,'createCommandEncoder', (_,enc) => ids.set(enc,++next));
  hook(GPUCommandEncoder.prototype,'beginComputePass', (enc,pass) => {
    const encoder = ids.get(enc);
    passes.set(pass,{encoder});
    events.push({op:'begin',encoder});
  });
  const pass = GPUComputePassEncoder.prototype;
  hook(pass,'setPipeline',(p,_,pipeline) => { passes.get(p).shader = pipelines.get(pipeline); });
  hook(pass,'setBindGroup',(p,_,index,group) => Object.assign(passes.get(p),{index,bindings:groups.get(group)}));
  hook(pass,'dispatchWorkgroups',(p,_,...grid) => events.push({op:'dispatch',...passes.get(p),grid}));
  hook(pass,'end',p => events.push({op:'end',encoder:passes.get(p).encoder}));
  hook(GPUCommandEncoder.prototype,'copyTextureToBuffer',(enc,_,src) =>
    events.push({op:'copy',encoder:ids.get(enc),level:src.mipLevel,texture:src.texture === texture ? 0 : -1}));
  hook(GPUCommandEncoder.prototype,'finish',(enc,cmd) => ids.set(cmd,ids.get(enc)));
  hook(device.queue,'submit',(_,result,commands) => events.push({op:'submit',encoders:commands.map(cmd => ids.get(cmd))}));
  hook(device.queue,'writeTexture',(_,result,dst) =>
    events.push({op:'upload',level:dst.mipLevel,texture:dst.texture === texture ? 0 : -1}));
  return {shaders, events, construction, stop() { for (const restore of undo.reverse()) restore(); }};
}

export async function setup() {
  const adapter = await navigator.gpu.requestAdapter();
  if (!adapter || adapter.info.isFallbackAdapter !== false) throw Error('Physical WebGPU adapter required');
  const device = await adapter.requestDevice();
  const errors = [];
  device.addEventListener('uncapturederror', e => errors.push(e.error.message));
  const scopes = ['out-of-memory','internal','validation'];
  scopes.forEach(s => device.pushErrorScope(s));
  const texture = device.createTexture({size:levels[0],format:'rgba32float',mipLevelCount:levels.length,
    usage:GPUTextureUsage.COPY_SRC | GPUTextureUsage.COPY_DST | GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.STORAGE_BINDING});
  const probe = observe(device,texture);
  const uploads = await Promise.all(['initial.bin','upload.bin'].map(async name => {
    const r = await fetch(name);
    if (!r.ok) throw Error(name+' '+r.status);
    return r.arrayBuffer();
  }));
  const sessions = [];
  async function session() {
    const value = await openBorrowedGraphics(device);
    sessions.push(value);
    return value;
  }
  const arms = {direct:await direct(await session(),texture)};
  const {openSceneMip} = await import('./scene_mip.mjs');
  arms.quarter = await openSceneMip(await session(),texture);
  arms.eighth = await openSceneMip(await session(),texture,'eighth.wasm');
  if (probe.events.length) throw Error('Opening a guest issued GPU work');
  window.replay = async (name, discard) => {
    const before = {...probe.construction};
    const outputs = levels.map(([w,h,z],level) => {
      device.queue.writeTexture({texture,mipLevel:level},uploads[level],{bytesPerRow:w*16,rowsPerImage:h},levels[level]);
      const buffer = device.createBuffer({size:prefix+pitch*h*z+suffix, mappedAtCreation:true,
        usage:GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST});
      new Uint8Array(buffer.getMappedRange()).fill(0xa5);
      buffer.unmap();
      return buffer;
    });
    try {
      let encoder = device.createCommandEncoder();
      const start = performance.now();
      if (name === 'omitted') arms.direct(encoder,true);
      else arms[name](encoder);
      const recordMs = performance.now()-start;
      if (discard) encoder = device.createCommandEncoder();
      levels.forEach((size,level) => encoder.copyTextureToBuffer({texture,mipLevel:level},
        {buffer:outputs[level],offset:prefix,bytesPerRow:pitch,rowsPerImage:size[1]},size));
      const cmd = encoder.finish();
      const submitted = performance.now();
      device.queue.submit([cmd]);
      await device.queue.onSubmittedWorkDone();
      const completed = performance.now();
      await Promise.all(outputs.map(b => b.mapAsync(GPUMapMode.READ)));
      const mapped = performance.now();
      const bytes = outputs.map(b => Array.from(new Uint8Array(b.getMappedRange())));
      const construction = {layouts:probe.construction.layouts-before.layouts, groups:probe.construction.groups-before.groups};
      return {bytes, events:probe.events.splice(0), construction, recordMs, queueMs:completed-submitted, mapMs:mapped-completed};
    } finally { outputs.forEach(b => b.destroy()); }
  };
  async function checkDevice() {
    for (const scope of [...scopes].reverse()) {
      const e = await device.popErrorScope();
      if (e) errors.push(scope+' '+e.message);
    }
    if (errors.length) throw Error(errors.join('\n'));
  }
  window.stopTrace = async () => {
    await checkDevice();
    probe.stop();
    scopes.forEach(s => device.pushErrorScope(s));
  };
  window.closeFixture = async () => {
    try {
      for (const s of sessions) await s.finish(false);
      await checkDevice();
    } finally { texture.destroy(); device.destroy(); }
  };
  const {vendor,device:id,description,architecture,driver,backend,isFallbackAdapter} = adapter.info;
  return {adapter:{vendor,id,description,architecture,driver,backend,isFallbackAdapter},shaders:probe.shaders};
}
