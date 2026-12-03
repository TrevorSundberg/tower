// Browser-side check transport. Only the two uploads and installed guests
// cross into the page. Node holds the independent references.
import {openBorrowedGraphics} from './graphics-imports.mjs';
import {openInstalledSceneMip} from './scene_mip.mjs';

const levels = [[13,11,5], [6,5,5]];
const prefix = 256, suffix = 32, pitch = 256;

// Correlate native pipeline, bind group and view identities at dispatch.
// Encoders and command buffers share an ID across finish and submit.
function observe(device, texture) {
  const shaders = [], events = [], undo = [];
  const construction = {views:0, layouts:0, groups:0};
  const modules = new WeakMap(), pipelines = new WeakMap(), groups = new WeakMap(), views = new WeakMap();
  const ids = new WeakMap(), passes = new WeakMap();
  const textures = new WeakMap([[texture,0]]);
  let next = 0, nextTexture = 1;
  function hook(owner, key, inspect) {
    const original = owner[key], descriptor = Object.getOwnPropertyDescriptor(owner,key);
    owner[key] = function(...args) {
      const result = original.apply(this,args);
      inspect(this,result,...args);
      return result;
    };
    undo.push(() => descriptor ? Object.defineProperty(owner,key,descriptor) : delete owner[key]);
  }
  hook(device,'createTexture',(_,target) => textures.set(target,nextTexture++));
  hook(GPUTexture.prototype,'createView', (target,view,desc) => {
    construction.views++;
    views.set(view,{texture:textures.get(target),...desc});
  });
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
    events.push({op:'copy',encoder:ids.get(enc),level:src.mipLevel,texture:textures.get(src.texture)}));
  hook(GPUCommandEncoder.prototype,'finish',(enc,cmd) => ids.set(cmd,ids.get(enc)));
  hook(device.queue,'submit',(_,result,commands) => events.push({op:'submit',encoders:commands.map(cmd => ids.get(cmd))}));
  hook(device.queue,'writeTexture',(_,result,dst) =>
    events.push({op:'upload',level:dst.mipLevel,texture:textures.get(dst.texture)}));
  return {shaders, events, construction, stop() { for (const restore of undo.reverse()) restore(); }};
}

export async function setup(compare) {
  const adapter = await navigator.gpu.requestAdapter();
  if (!adapter || adapter.info.isFallbackAdapter !== false) throw Error('Physical WebGPU adapter required');
  const device = await adapter.requestDevice();
  const errors = [];
  device.addEventListener('uncapturederror', e => errors.push(e.error.message));
  const scopes = ['out-of-memory','internal','validation'];
  scopes.forEach(s => device.pushErrorScope(s));
  const createTarget = () => device.createTexture({size:levels[0],format:'rgba32float',mipLevelCount:levels.length,
    usage:GPUTextureUsage.COPY_SRC | GPUTextureUsage.COPY_DST | GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.STORAGE_BINDING});
  const texture = createTarget();
  const probe = observe(device,texture);
  const uploads = await Promise.all(['initial.bin','upload.bin'].map(async name => {
    const r = await fetch(name);
    if (!r.ok) throw Error(name+' '+r.status);
    return r.arrayBuffer();
  }));
  const baseline = compare && await import('./baseline/scene_mip.mjs');
  const oldProvider = compare && await import('./baseline/graphics-imports.mjs');
  const calls = [];
  // Observe the actual exports entered by the host. Internal Tower calls do
  // not cross this boundary. Restore the native entry before timed opens.
  const instantiate = WebAssembly.instantiate;
  WebAssembly.instantiate = async (...args) => {
    const instance = await instantiate.apply(WebAssembly,args);
    const exports = {...instance.exports};
    for (const name of ['record_scene_mip','record_scene','record_selected_level']) {
      if (exports[name]) exports[name] = (...args) => {
        calls.push(name);
        return instance.exports[name](...args);
      };
    }
    return {exports};
  };
  let session, record, mip, pair, views, handles;
  let tracing = true;
  const selectedViews = [];
  function observeHandles() {
    handles = {encoders:[],passes:[],objects:[]};
    const select = session.imports.webgpu_borrow_layer_view.wasm;
    session.imports.webgpu_borrow_layer_view.wasm = (...args) => {
      const id = select(...args);
      selectedViews.push(id);
      return id;
    };
    for (const [name,kind] of [
      ['webgpu_encoder_compute','passes'], ['webgpu_compute_layout','objects'],
      ['webgpu_plane_pair_group','objects'], ['webgpu_device_group_entries','objects'],
    ]) {
      const imports = session.imports;
      const fn = imports[name].wasm ?? imports[name];
      const wrapped = (...args) => {
        const id = fn(...args);
        if (kind==='passes') handles.encoders.push(args[0]);
        handles[kind].push(id);
        return id;
      };
      if (imports[name].wasm) imports[name].wasm = wrapped;
      else imports[name] = wrapped;
    }
  }
  window.openFixture = async legacy => {
    await session?.finish(false);
    const initialViews = probe.construction.views, initialEvents = probe.events.length;
    const start = performance.now();
    session = await (legacy ? oldProvider.openBorrowedGraphics : openBorrowedGraphics)(device);
    if (legacy) {
      const pair = await baseline.openInstalledSceneMip(session,'baseline/scene_mip.wasm');
      record = baseline.sceneMipRecorder(session, texture, pair.planes, pair.mip);
      mip = pair.mip;
    } else {
      if (tracing) observeHandles();
      pair = await openInstalledSceneMip(session);
      selectedViews.length = 0;
      record = pair.recorder(texture);
      views = selectedViews.splice(0);
      mip = pair.mip;
    }
    const openMs = performance.now() - start;
    if (probe.events.length !== initialEvents) throw Error('Opening a guest issued GPU work');
    return {openMs, shaders:probe.shaders, viewCount:probe.construction.views-initialViews};
  };
  window.replay = async (omitted, discard, swapped, target = texture, draw = record, afterRecord) => {
    const before = {...probe.construction}, eventStart = probe.events.length;
    const outputs = levels.map(([w,h,z],level) => {
      device.queue.writeTexture({texture:target,mipLevel:level},uploads[level],{bytesPerRow:w*16,rowsPerImage:h},levels[level]);
      const buffer = device.createBuffer({size:prefix+pitch*h*z+suffix, mappedAtCreation:true,
        usage:GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST});
      new Uint8Array(buffer.getMappedRange()).fill(0xa5);
      buffer.unmap();
      return buffer;
    });
    try {
      let encoder = device.createCommandEncoder();
      const start = performance.now();
      if (omitted) {
        const [src,dst] = levels.map((_,baseMipLevel) => session.borrow(texture.createView({
          dimension:'2d-array',baseMipLevel,mipLevelCount:1,baseArrayLayer:0,arrayLayerCount:5})));
        const pass = encoder.beginComputePass();
        try { mip.record(pass,src,dst,...levels[1]); }
        finally { pass.end(); }
      } else if (swapped) {
        const [color,depth,...rest] = views;
        pair.record(encoder,[depth,color,...rest],...levels[0]);
      } else draw(encoder);
      const recordMs = performance.now()-start;
      afterRecord?.();
      if (discard) encoder = device.createCommandEncoder();
      levels.forEach((size,level) => encoder.copyTextureToBuffer({texture:target,mipLevel:level},
        {buffer:outputs[level],offset:prefix,bytesPerRow:pitch,rowsPerImage:size[1]},size));
      const cmd = encoder.finish();
      const submitted = performance.now();
      device.queue.submit([cmd]);
      await device.queue.onSubmittedWorkDone();
      const completed = performance.now();
      await Promise.all(outputs.map(b => b.mapAsync(GPUMapMode.READ)));
      const mapped = performance.now();
      const bytes = outputs.map(b => Array.from(new Uint8Array(b.getMappedRange())));
      const construction = Object.fromEntries(Object.keys(before).map(k => [k,probe.construction[k]-before[k]]));
      return {bytes, calls:calls.splice(0), events:probe.events.splice(0).slice(eventStart), construction, recordMs, queueMs:completed-submitted, mapMs:mapped-completed};
    } finally { outputs.forEach(b => b.destroy()); }
  };
  // Probe each actual selected ID in its original slot using the other live
  // recorder's four inputs. Discard these encoders without submitting them.
  const retired = [], targets = [];
  function liveCounts(batches) {
    return batches.map(batch => batch.reduce((count, id, index) => {
      const inputs = views.slice();
      inputs[index] = id;
      const encoder = device.createCommandEncoder();
      try { pair.record(encoder,inputs,...levels[0]); }
      catch (error) {
        if (error.message !== 'Invalid or expired WebGPU handle') throw error;
        return count;
      } finally { encoder.finish(); }
      return count+1;
    },0));
  }
  window.replaceTarget = async (release, inspect, cacheSurvivor) => {
    const target = createTarget();
    targets.push(target);
    selectedViews.length = 0;
    const start = performance.now();
    const draw = pair.recorder(target);
    const setupMs = performance.now()-start;
    const ids = selectedViews.splice(0);
    const batches = [views,...retired,ids];
    const before = inspect && liveCounts(batches);
    let releaseMs;
    const replaced = await window.replay(false,false,false,target,draw,() => {
      if (inspect && cacheSurvivor) {
        const encoder = device.createCommandEncoder();
        record(encoder);
        encoder.finish();
      }
      if (release) {
        const start = performance.now();
        draw.release();
        releaseMs = performance.now()-start;
        if (inspect) probe.events.push({op:'release'});
      }
    });
    const survivor = await window.replay(false,false,false);
    if (release) {
      draw.release();
      if (inspect) {
        const encoder = device.createCommandEncoder();
        try { draw(encoder); throw Error('Released recorder accepted work'); }
        catch (error) { if (error.message !== 'Scene/mip recorder is released') throw error; }
        encoder.finish();
      }
    }
    const repeat = await window.replay(false,false,false);
    const after = inspect && liveCounts(batches);
    if (inspect) retired.push(ids);
    else targets.pop().destroy();
    return {setupMs,releaseMs,ids,survivorIds:views,before,after,replaced,survivor,repeat};
  };
  window.releaseSurvivor = () => {
    const previous = record, ids = views;
    selectedViews.length = 0;
    const control = pair.recorder(texture);
    views = selectedViews.splice(0);
    previous.release();
    previous.release();
    const counts = liveCounts([ids,...retired,views]);
    control.release();
    return counts;
  };
  // Check real callback-local IDs after both a completed guest and a failure
  // inside the second pass. Keep the foreign view live for the entire check.
  window.checkRecovery = async () => {
    const other = await openBorrowedGraphics(device);
    const invalid = 'Invalid or expired WebGPU handle';
    const rejects = (fn,message) => {
      try { fn(); }
      catch (error) { if (error.message===message) return error.message; throw error; }
      throw Error('Expected '+message);
    };
    function expired(expected) {
      const api = session.imports;
      const counts = [new Set(handles.encoders).size,handles.passes.length,handles.objects.length];
      if (counts.some((n,i) => n!==expected[i])) throw Error('Unexpected temporary handles '+counts);
      for (const id of handles.encoders) rejects(() => api.webgpu_encoder_compute.wasm(id),invalid);
      for (const id of handles.passes) rejects(() => api.webgpu_compute_end.wasm(id),invalid);
      const pass = device.createCommandEncoder().beginComputePass();
      try {
        session.recordComputePass(pass, p => {
          for (const id of handles.objects) rejects(() => api.webgpu_compute_group.wasm(p,0,id),invalid);
        });
      } finally { pass.end(); }
      for (const ids of Object.values(handles)) ids.length = 0;
      probe.events.length = 0;
      return counts;
    }
    try {
      const normal = expired([1,2,3]);
      const select = session.imports.webgpu_borrow_layer_view.wasm;
      let textureId, revoked;
      rejects(() => session.borrowTextureViews(texture, id => {
        textureId = id;
        revoked = select(id,0,1,1,false);
        rejects(() => other.imports.webgpu_borrow_layer_view.wasm(id,0,1,1,false),'Invalid or expired caller texture');
        throw Error('cancel selection');
      }),'cancel selection');
      rejects(() => select(textureId,0,1,1,false),'Invalid or expired caller texture');
      const partial = device.createCommandEncoder();
      rejects(() => pair.record(partial,[revoked,...views.slice(1)],...levels[0]),invalid);
      partial.finish();
      expired([1,1,0]);
      calls.length = 0;
      const encoder = device.createCommandEncoder();
      const foreign = other.borrow(texture.createView({dimension:'2d-array',baseMipLevel:1,mipLevelCount:1}));
      const message = rejects(() => pair.record(encoder,[...views.slice(0,-1),foreign],...levels[0]),invalid);
      encoder.finish();
      const events = probe.events.splice(0);
      const entries = calls.splice(0);
      const error = expired([1,2,2]);
      session.recordComputeEncoder(encoder, id => {
        rejects(() => other.imports.webgpu_encoder_compute.wasm(id),invalid);
        rejects(() => session.imports.webgpu_encoder_finish.wasm(id),invalid);
        rejects(() => session.recordComputeEncoder(encoder,() => {}),'WebGPU command batch is already in use');
      });
      return {events,entries,normal,error,message};
    } finally { await other.finish(false); }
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
    WebAssembly.instantiate = instantiate;
    tracing = false;
    scopes.forEach(s => device.pushErrorScope(s));
  };
  window.closeFixture = async () => {
    try {
      await session?.finish(false);
      await checkDevice();
    } finally { for (const t of targets) t.destroy(); texture.destroy(); device.destroy(); }
  };
  const {vendor,device:id,description,architecture,driver,backend,isFallbackAdapter} = adapter.info;
  return {vendor,id,description,architecture,driver,backend,isFallbackAdapter};
}
