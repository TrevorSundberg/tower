// Run in a fresh document. This caller owns the GPUDevice, resources, validation scopes
// and queue-completion notifications. The Wasm guest records both passes and presents.
import {openBorrowedGraphics} from '../../../playground/src/graphics-imports.mjs';
import {observeResidentGroups} from './check_resident_groups.mjs';

const requireCheck = (ok, message) => { if (!ok) throw Error(message); };
const same = (a,b) => a.length === b.length && a.every((v,i) => v === b[i]);
const sha = async bytes => Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',bytes)),
  b => b.toString(16).padStart(2,'0')).join('');

async function load(url) {
  const response = await fetch(url);
  if (!response.ok) throw Error(url+' HTTP '+response.status);
  return new Uint8Array(await response.arrayBuffer());
}

function inspectPair(events, device, queue, views, groups, width, height, resident) {
  const calls = name => events.filter(e => e.name === name);
  function one(name) {
    const matches = calls(name);
    requireCheck(matches.length === 1,'Expected one '+name+' for the pair, saw '+matches.length);
    return matches[0];
  }
  const encoder = one('createCommandEncoder'), produce = one('beginComputePass'), present = one('beginRenderPass');
  const finish = one('finish'), submit = one('submit'), ends = calls('end'), set = calls('setPipeline');
  const dispatch = one('dispatchWorkgroups'), draw = one('draw');
  const order = [encoder,produce,dispatch,ends[0],present,draw,ends[1],finish,submit].map(e => events.indexOf(e));
  requireCheck(order.every((pos,i) => pos >= 0 && (!i || order[i-1] < pos)) &&
    encoder.object === device && [produce,present,finish].every(e => e.object === encoder.id) &&
    dispatch.object === produce.id && same(dispatch.args,[width,height,1]) && ends[0].object === produce.id &&
    draw.object === present.id && same(draw.args,[3,1,0,0]) && ends[1].object === present.id &&
    submit.object === queue && same(submit.commands,[finish.id]), 'Unexpected encoder/pass/submit sequence');
  const pipelines = [one('createComputePipeline'),resident ?? one('createRenderPipeline')];
  if (resident) requireCheck(!calls('createRenderPipeline').length,'Rebuilt resident pipeline');
  requireCheck(set.length === 2 && set.every((e,i) => e.object === [produce,present][i].id &&
    e.pipeline === pipelines[i].id) && pipelines[1].format === 'rgba8unorm-srgb','Unexpected pipelines');
  const sets = calls('setBindGroup');
  requireCheck(same(sets.map(e => e.index),resident?[0,1,0,1]:[0,1,0,1,2]),'Missing bind group');
  const bound = sets.map((e,i) => {
    const k = i < 2 ? 0 : 1;
    const g = calls('createBindGroup').find(g => g.id === e.group);
    requireCheck(g?.object === device && e.object === [produce,present][k].id &&
      calls('getBindGroupLayout').some(l => l.object === pipelines[k].id && l.index === e.index && l.id === g.layout),
      'Group belongs to the wrong pipeline or pass');
    return g;
  });
  const uniform = {binding:30,resource:groups.uniform,offset:0,size:128};
  const match = (entries,expect) => entries.length === expect.length && expect.every((entry,i) =>
    Object.entries(entry).every(([key,v]) => entries[i][key] === v));
  requireCheck(match(bound[0].entries,[uniform]) && match(bound[2].entries,[uniform,
    {binding:298,resource:groups.lut},{binding:806,resource:groups.sampler}]),'Unexpected caller bindings');
  requireCheck(bound[1].layout !== bound[3].layout && match(bound[1].entries,[
    {binding:196,resource:views[0]},{binding:4,resource:views[1]}]) &&
    match(bound[3].entries,[{binding:4,resource:views[1]}]),'Incorrect history parity, binding or layout');
  const target = one('createTexture'), read = one('copyTextureToBuffer'), raw = resident ? null : one('copyBufferToBuffer');
  requireCheck(read.texture === target.id && read.pitch === 256 && (!raw || raw.source === bound[4].entries[0].resource) &&
    one('copyTextureToTexture').texture === target.id && one('createView').id === present.view,
    'Readbacks must observe the rendered target and fragment probe');
  return {encoder:encoder.id,command:finish.id,queue,producer:produce.id,present:present.id,
    pipelines:pipelines.map(p => p.id),groups:bound.map(g => g.id),layouts:bound.map(g => g.layout),
    previous:views[0],written:views[1],read:bound[3].entries[0].resource,
    target:target.id,probe:raw?.source,mapped:raw?[raw.buffer,read.buffer]:[read.buffer]};
}

// Submit a caller-owned copy after the provider has finished. The first texel
// of each history, LUT and uniform prefix must still be readable on this queue.
async function callerRead(device, histories, lut, uniform) {
  const buffer = device.createBuffer({size:512,usage:GPUBufferUsage.COPY_DST|GPUBufferUsage.MAP_READ});
  try {
    const encoder = device.createCommandEncoder();
    [...histories,lut].forEach((texture,i) => encoder.copyTextureToBuffer({texture},{buffer,offset:i*8},[1,1,1]));
    encoder.copyBufferToBuffer(uniform,0,buffer,32,132);
    device.queue.submit([encoder.finish()]);
    await device.queue.onSubmittedWorkDone();
    await buffer.mapAsync(GPUMapMode.READ);
    return new Uint8Array(buffer.getMappedRange()).slice(0,164);
  } finally { buffer.destroy(); }
}

export async function checkBorrowedHistory(wasmURL,lutURL,generatedURL) {
  const local = file => new URL(file,import.meta.url);
  const [wasm,lut,vs,cs,fs] = await Promise.all([wasmURL,lutURL,local('../../examples/shader_fragment/webgpu/shaders/triangle.wgsl'),
    local('borrowed_history_producer.wgsl'),local('borrowed_history_present.wgsl')].map(load));
  const generated = generatedURL && await load(generatedURL);
  if (generated) {
    const receipt = new TextDecoder().decode(await load(generatedURL+'.manifest'));
    requireCheck(receipt.split('\n').includes('sha256='+await sha(generated)), 'Generated WGSL receipt mismatch');
  }
  const hashes = Object.fromEntries(await Promise.all(Object.entries(generated?{wasm,lut,vs,cs,fs,generated}:{wasm,lut,vs,cs,fs}).map(async ([k,v]) => [k,await sha(v)])));
  requireCheck(lut.length === 262144 && hashes.lut === '614c7033034d8832e88022b6f9041adaf03aa6d15a2947b85101fc5d7c6f26b3','Wrong shipping LUT');
  requireCheck(navigator.gpu.wgslLanguageFeatures.has('readonly_and_readwrite_storage_textures'),'Storage reads unavailable');
  const obs = observeResidentGroups(true), {events,mappings,captures,id} = obs;
  const count = (name,object) => events.filter(e => e.name === name && e.object === object).length;
  const owns = [], frames = [], generations = [], errors = [];
  let device, session, staleHandle;
  try {
    const adapter = await navigator.gpu.requestAdapter();
    device = await adapter.requestDevice();
    requireCheck(obs.adapter.isFallbackAdapter === false,'Hardware adapter required');
    device.addEventListener('uncapturederror',e => errors.push(e.error.message));
    const queue = device.queue;
    const volume = device.createTexture({size:[32,32,32],dimension:'3d',format:'rgba16float',
      usage:GPUTextureUsage.COPY_DST|GPUTextureUsage.COPY_SRC|GPUTextureUsage.TEXTURE_BINDING});
    owns.push(volume);
    queue.writeTexture({texture:volume},lut,{bytesPerRow:256,rowsPerImage:32},[32,32,32]);
    const lutView = volume.createView();
    const filters = ['linear','nearest'].map(mode => device.createSampler({addressModeU:'clamp-to-edge',
      addressModeV:'clamp-to-edge',addressModeW:'clamp-to-edge',magFilter:mode,minFilter:mode,mipmapFilter:mode}));
    const uniform = device.createBuffer({size:10240,usage:GPUBufferUsage.UNIFORM|GPUBufferUsage.COPY_DST|GPUBufferUsage.COPY_SRC});
    owns.push(uniform);
    const guard = new Uint8Array(4).fill(0xa5);
    queue.writeBuffer(uniform,128,guard);
    const stages = [['vertex',vs],['producer',cs],['present',fs]].map(([path,data]) =>
      ({path:path+'.wgsl',wgsl:new TextDecoder().decode(data)}));
    const module = await WebAssembly.compile(wasm);
    const variants = generated ? ['probe','memory'] : ['probe'];
    const frameCount = generated ? 8 : 4;
    for (const variant of variants) for (const [width,height] of [[2,2],[5,3]]) {
      const memoryStage = variant === 'memory';
      let resident;
      const generationStart = events.length;
      const textures = Array.from({length:2},() => device.createTexture({size:[width,height],format:'rgba16float',
        usage:GPUTextureUsage.TEXTURE_BINDING|GPUTextureUsage.STORAGE_BINDING|GPUTextureUsage.COPY_SRC}));
      owns.push(...textures);
      const views = textures.map(t => t.createView());
      const gen = {width,height,variant,textures:textures.map(id),views:views.map(id)};
      generations.push(gen);
      session = await openBorrowedGraphics(device,memoryStage ? stages.filter(s=>s.path==='producer.wgsl') : stages);
      let guest;
      const memory = () => new Uint8Array(guest.memory.buffer);
      const env = Object.fromEntries(Object.entries(session.imports).map(([k,f]) => [k,f.wasm ?? ((...args) => f({memory},...args))]));
      guest = (await WebAssembly.instantiate(module,{env,tower:{trap(p,offset) {
        throw Error(variant+' '+width+'x'+height+' '+frames.length+' '+new TextDecoder().decode(memory().subarray(p,memory().indexOf(0,p)))+' at '+offset);
      }}})).exports;
      guest.tower_main();
      if (memoryStage) {
        for (const [vertex,bytes] of [[1,vs],[0,generated]]) {
          const ptr = guest.mixed_reserve(vertex,bytes.length);
          memory().set(bytes,ptr);
        }
      }
      if (generated) guest.history_use_memory(memoryStage);
      const p = guest.history_params();
      let params = memory().slice(p,p+guest.history_params_size());
      requireCheck(params.length === 128,'Uniform range changed');
      if (!generated && generations.length === 1) queue.writeBuffer(uniform,0,params);
      const handles = views.map(session.borrow), globals = [uniform,lutView,...filters].map(session.borrow);
      guest.history_extent(width,height,...handles);
      for (let i=0; i<frameCount; i++) {
        const biased = i >= 4;
        if (generated && i % 4 === 0) {
          guest.history_bias(biased);
          params = memory().slice(p,p+guest.history_params_size());
          queue.writeBuffer(uniform,0,params);
        }
        const first = events.length;
        try { guest.history_begin(); } catch (e) { throw Error(variant+' '+width+'x'+height+' frame '+i+' '+e.message); }
        if (memoryStage && !resident) {
          let status;
          const until = performance.now()+10000;
          while (!(status=guest.mixed_status()) && performance.now()<until) await new Promise(resolve=>setTimeout(resolve,1));
          if (status!==1) {
            const addr=guest.mixed_message();
            throw Error('Memory pipeline request '+status+' '+new TextDecoder().decode(memory().subarray(addr,memory().indexOf(0,addr))));
          }
          const created = events.slice(first);
          resident = created.find(e=>e.name==='createRenderPipelineAsync');
          requireCheck(resident && created.filter(e=>e.name==='createShaderModule').length===2 &&
            created.some(e=>e.id===resident.fragment && e.name==='createShaderModule' && e.code===new TextDecoder().decode(generated)), 'Memory pipeline or fragment mismatch');
        } else if (memoryStage) {
          requireCheck(!events.slice(first).some(e=>['createRenderPipelineAsync','createShaderModule'].includes(e.name)), 'Rebuilt shader for a frame update');
        }
        if (staleHandle && i === 0) {
          const prior = events.length;
          try { guest.history_probe(staleHandle); } catch (e) { gen.stale = e.message; }
          requireCheck(/expired WebGPU handle/.test(gen.stale) && !events.slice(prior).some(e => e.name === 'createBindGroup'),
            'Old view handle reached group construction');
        }
        if (i === 0) {
          device.pushErrorScope('validation');
          try { guest.history_probe(globals[1]); }
          finally { gen.invalid = (await device.popErrorScope())?.message; }
          requireCheck(/binding: 4/i.test(gen.invalid) && /3D|StorageBinding/i.test(gen.invalid),'Wrong view accepted: '+gen.invalid);
        }
        const index = frames.length, linear = !!guest.history_linear();
        obs.hold = true;
        guest.history_record(...globals);
        obs.hold = false;
        const row = inspectPair(events.slice(first),id(device),id(queue),[id(views[i%2]),id(views[1-i%2])],
          {uniform:id(uniform),lut:id(lutView),sampler:id(filters[linear?0:1])},width,height,resident);
        frames.push({...row,width,height,linear,variant,biased,parity:i%2,capture:captures[index]});
        requireCheck(obs.completions.length === index+1,'Missing snapshot for paired submit');
        await obs.completions[index];
        requireCheck(!count('destroy',row.target) && !count('destroy',row.probe),'Early frame disposal');
        obs.releases[index]();
        await new Promise(resolve => setTimeout(resolve,0));
        guest.history_completed();
        requireCheck(count('destroy',row.target) === 1 && (!row.probe || count('destroy',row.probe) === 1) &&
          row.mapped.every(n => !count('destroy',n)) && [device,uniform,volume,...textures].every(o => !count('destroy',id(o))),
          'Frame or application ownership lost across completion');
      }
      if (memoryStage) {
        const generation = events.slice(generationStart);
        requireCheck(generation.filter(e=>e.name==='createRenderPipelineAsync').length===1 &&
          generation.filter(e=>e.name==='createRenderPipeline').length===0 &&
          generation.filter(e=>e.name==='createShaderModule').length===3, 'Unexpected generation rebuild');
        guest.mixed_close();
      }
      staleHandle = handles[0];
      const finishing = session;
      session = undefined;
      (await finishing.finish(true)).bitmap.close();
      for (const f of frames.slice(-frameCount)) {
        const maps = f.mapped.map(n => mappings.find(m => m.buffer === n).bytes);
        const rgba = maps.at(-1), raw = f.probe && maps[0];
        requireCheck(f.mapped.every(n => count('destroy',n) === 1),'Mapped buffer survived finish');
        requireCheck(maps.every(m=>m.slice(-4).every(v=>v===0)),'Readback guard changed');
        f.rgba = [];
        for (let y=0; y<height; y++) {
          f.rgba.push(...rgba.slice(y*256,y*256+width*4));
          requireCheck(rgba.slice(y*256+width*4,(y+1)*256).every(v => v === 0),'Row padding changed');
        }
        requireCheck(same(f.capture,f.rgba),'Canvas differs from sRGB attachment');
        if (memoryStage) {
          const expected = frames.find(ref=>ref.variant==='probe' && ref.width===width && ref.height===height &&
            ref.biased===f.biased && ref.linear===f.linear && ref.parity===f.parity);
          requireCheck(expected && same(expected.rgba,f.rgba),'Stored pixels differ from the same-device probe');
        }
        if (raw) f.float = [...new Float32Array(Uint8Array.from(raw.slice(0,-4)).buffer)];
      }
      requireCheck([device,uniform,volume,...textures].every(o => !count('destroy',id(o))),'Borrow destroyed on finish');
      const caller = await callerRead(device,textures,volume,uniform);
      const history = new Float16Array(caller.buffer,0,8);
      const inputs = new Float32Array(params.buffer);
      requireCheck(same([...history],[...inputs.slice(4,8),...inputs.slice(0,4)]) &&
        same(caller.slice(16,24),lut.slice(0,8)) && same(caller.slice(32,160),params) &&
        same(caller.slice(160,164),guard),'Caller read after finish failed');
      gen.callerRead = [...caller];
      gen.callerCleanup = events.length;
      for (const texture of textures) { texture.destroy(); owns.splice(owns.indexOf(texture),1); }
    }
    const uploads = events.filter(e => e.name === 'writeTexture');
    const uploadHash = await sha(obs.upload);
    requireCheck(uploads.length === 1 && uploads[0].object === id(queue) && uploads[0].texture === id(volume) &&
      uploads[0].bytes === lut.length && uploadHash === hashes.lut && !errors.length,'Unexpected upload or validation error: '+errors);
    hashes.upload = uploadHash;
    return {adapter:obs.adapter,device:id(device),queue:id(device.queue),uniform:id(uniform),volume:id(volume),
      lutView:id(lutView),samplers:filters.map(id),hashes,generations,frames,events,mappings,errors};
  } finally {
    obs.hold = false;
    obs.releases.forEach(release => release());
    try { if (session) await session.finish(false); }
    finally { for (const object of owns) object.destroy(); device?.destroy(); obs.restore(); }
  }
}
