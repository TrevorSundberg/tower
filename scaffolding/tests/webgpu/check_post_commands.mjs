// Browser WebIDL boundary for the six-word postCommands fixture. Run in a
// fresh document. The trace records successful calls on the real prototypes.
import {createCallerPassRecorder} from '../../../playground/src/graphics-imports.mjs';

const mdi = 'chromium-experimental-multi-draw-indirect';
const format = 'rgba8unorm-srgb';
const compactBase = 126641344;
function check(ok, message) { if (!ok) throw Error(message); }
function equal(actual, expected, label) {
  check(JSON.stringify(actual) === JSON.stringify(expected),
    label + ': ' + JSON.stringify(actual) + ' expected ' + JSON.stringify(expected));
}
function trace() {
  const ids = new WeakMap(), events = [], restore = [];
  let next = 0;
  function id(obj) { if (!ids.has(obj)) ids.set(obj,++next); return ids.get(obj); }
  function observe(type, name, fields) {
    const proto = type.prototype, original = proto[name];
    proto[name] = function(...args) {
      const result = original.apply(this,args);
      events.push({name,receiver:id(this),...fields(args,result)});
      return result;
    };
    restore.push(() => { proto[name] = original; });
  }
  observe(GPUCommandEncoder,'beginComputePass',(_,p) => ({pass:id(p)}));
  observe(GPUComputePassEncoder,'dispatchWorkgroups',([x]) => ({x}));
  observe(GPUComputePassEncoder,'end',() => ({}));
  observe(GPUCommandEncoder,'beginRenderPass',([d],p) => {
    const a = d.colorAttachments[0];
    return {pass:id(p),label:d.label,view:id(a.view),load:a.loadOp,store:a.storeOp,
      defaultClear:!('clearValue' in a),timestamps:d.timestampWrites ? id(d.timestampWrites.querySet) : null};
  });
  for (const type of [GPURenderPassEncoder,GPURenderBundleEncoder]) {
    observe(type,'setPipeline',([p]) => ({pipeline:id(p)}));
    observe(type,'setBindGroup',([slot,g]) => ({slot,group:id(g)}));
    observe(type,'setIndexBuffer',([b,format,offset,size]) => ({buffer:id(b),format,offset,size}));
  }
  if (typeof GPURenderPassEncoder.prototype.multiDrawIndexedIndirect === 'function')
    observe(GPURenderPassEncoder,'multiDrawIndexedIndirect',([a,offset,max,c,countOffset]) =>
      ({args:id(a),offset,max,counts:id(c),countOffset}));
  observe(GPURenderBundleEncoder,'drawIndexedIndirect',([a,offset]) => ({args:id(a),offset}));
  observe(GPURenderBundleEncoder,'finish',(_,bundle) => ({bundle:id(bundle)}));
  observe(GPURenderPassEncoder,'executeBundles',([bundles]) => ({bundles:bundles.map(id)}));
  observe(GPURenderPassEncoder,'end',() => ({}));
  observe(GPUCommandEncoder,'finish',(_,command) => ({command:id(command)}));
  observe(GPUQueue,'submit',([commands]) => ({commands:commands.map(id)}));
  return {id,events,restore:() => restore.reverse().forEach(fn => fn())};
}

export async function checkPostCommands(wasmUrl) {
  const adapter = await navigator.gpu.requestAdapter();
  check(adapter && !adapter.info.isFallbackAdapter,'Hardware WebGPU adapter required');
  const [program, fragmentCode, producerCode] = await Promise.all([
    WebAssembly.compileStreaming(fetch(wasmUrl)), ...['caller_indexed.wgsl','post_commands.wgsl'].map(
      file => fetch(new URL(file,import.meta.url)).then(r => r.text()))]);
  const features = [...adapter.features].sort();
  const identity = adapter => Object.fromEntries(['vendor','architecture','device','description','backend','driver',
    'isFallbackAdapter'].map(k => [k,adapter.info[k]]));
  const result = {adapter:identity(adapter),features,devices:[]};
  for (const enable of features.includes(mdi) ? [false,true] : [false]) {
    const requiredFeatures = features.includes('timestamp-query') ? ['timestamp-query'] : [];
    if (enable) requiredFeatures.push(mdi);
    const selected = enable ? await navigator.gpu.requestAdapter() : adapter;
    check(selected,'Adapter unavailable for second device');
    equal(identity(selected),identity(adapter),'same hardware adapter');
    const device = await selected.requestDevice({requiredFeatures});
    const t = trace();
    try {
      const path = device.features.has(mdi) && typeof GPURenderPassEncoder.prototype.multiDrawIndexedIndirect === 'function';
      const runs = await qualify(device,path,program,fragmentCode,producerCode,t);
      result.devices.push({device:t.id(device),granted:[...device.features].sort(),path:path?'mdi':'bundle',...runs});
    } finally { t.restore(); device.destroy(); }
  }
  // WebIDL does not expose a parent device on a pass or pipeline. The caller
  // owns the validation scope which receives errors for mixed-device inputs.
  result.foreignDevice = await checkForeignPipeline();
  return result;
}

async function checkForeignPipeline() {
  const getDevice = async () => (await navigator.gpu.requestAdapter()).requestDevice();
  const owner = await getDevice();
  try {
    const other = await getDevice();
    try {
      const code = '@vertex fn v() -> @builtin(position) vec4f { return vec4f(); } @fragment fn f() -> @location(0) vec4f { return vec4f(); }';
      const module = other.createShaderModule({code});
      const foreign = await other.createRenderPipelineAsync({layout:'auto',vertex:{module,entryPoint:'v'},
        fragment:{module,entryPoint:'f',targets:[{format}]}});
      const encoder = owner.createCommandEncoder();
      const target = owner.createTexture({size:[1,1],format,usage:GPUTextureUsage.RENDER_ATTACHMENT});
      const recorder = createCallerPassRecorder(owner);
      owner.pushErrorScope('validation');
      const pass = encoder.beginRenderPass({colorAttachments:[{view:target.createView(),loadOp:'clear',storeOp:'store'}]});
      recorder.record(pass,(scope,borrow) => recorder.imports.webgpu_active_pipeline.wasm(scope,borrow(foreign)));
      pass.end();
      encoder.finish();
      const error = await owner.popErrorScope();
      check(error instanceof GPUValidationError && /device/i.test(error.message),'Missing foreign-device validation error');
      target.destroy();
      return error.message;
    } finally { other.destroy(); }
  } finally { owner.destroy(); }
}

async function qualify(device, counted, program, fragmentCode, producerCode, t) {
  const {id,events} = t, queue = device.queue;
  device.pushErrorScope('validation');
  const errors = [];
  device.addEventListener('uncapturederror',e => errors.push(e.error.message));
  const shader = device.createShaderModule({code:fragmentCode});
  const pipeline = await device.createRenderPipelineAsync({layout:'auto',vertex:{module:shader,entryPoint:'vertex_main'},
    fragment:{module:shader,entryPoint:'fragment_main',targets:[{format}]}});
  const producer = await device.createComputePipelineAsync({layout:'auto',
    compute:{module:device.createShaderModule({code:producerCode}),entryPoint:'produce'}});
  const recorder = createCallerPassRecorder(device);
  const env = Object.fromEntries(Object.entries(recorder.imports).map(([k,v]) => [k,v.wasm]));
  const guest = (await WebAssembly.instantiate(program,{env})).exports;
  guest.tower_main();
  const countBytes = Number(guest.count_offset_bytes());
  equal(countBytes,20,'indexed ABI');
  const makeBuffer = (size,usage) => device.createBuffer({size,usage});
  const index = makeBuffer(8,GPUBufferUsage.INDEX | GPUBufferUsage.COPY_DST);
  queue.writeBuffer(index,0,new Uint16Array([0,1,2,0]));
  const gain = makeBuffer(16,GPUBufferUsage.UNIFORM); // zero; history controls the stored red channel
  const lut = device.createTexture({size:[1,1,1],dimension:'3d',format:'rgba8unorm',usage:GPUTextureUsage.TEXTURE_BINDING});
  const material = device.createBindGroup({layout:pipeline.getBindGroupLayout(0),entries:[
    {binding:30,resource:{buffer:gain}},{binding:298,resource:lut.createView()},{binding:806,resource:device.createSampler()}]});
  const query = device.features.has('timestamp-query') && device.createQuerySet({type:'timestamp',count:2});
  const canvas = new OffscreenCanvas(2,1), context = canvas.getContext('webgpu');
  const configure = () => context.configure({device,format:'rgba8unorm',viewFormats:[format],
    alphaMode:'premultiplied',usage:GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC});
  const cases = [], caches = [], retired = [], cancelled = [];
  let lastScope, lastBundle;
  for (const base of [0,compactBase]) {
    const arena = makeBuffer(base+44,GPUBufferUsage.INDIRECT | GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_SRC);
    const controls = makeBuffer(16,GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST);
    const aligned = base - base % device.limits.minStorageBufferOffsetAlignment;
    const inputs = device.createBindGroup({layout:producer.getBindGroupLayout(0),entries:[
      {binding:0,resource:{buffer:arena,offset:aligned}},{binding:1,resource:{buffer:controls}}]});
    const dst = makeBuffer(280,GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST);
    for (const width of [2,3]) {
      canvas.width = width;
      configure();
      const history = [0,1].map(parity => {
        const texture = device.createTexture({size:[width,1],format:'rgba16float',
          usage:GPUTextureUsage.STORAGE_BINDING | GPUTextureUsage.COPY_DST});
        const bright = Boolean(parity) === (width === 2);
        queue.writeTexture({texture},new Uint16Array([bright?0x3c00:0x3400,0,0,0]),{},[1,1]);
        const group = device.createBindGroup({layout:pipeline.getBindGroupLayout(1),entries:[{binding:4,resource:texture.createView()}]});
        return {texture,group,red:bright?255:137,bundles:new Map()};
      });
      function bind(pass,group) {
        pass.setPipeline(pipeline);
        pass.setBindGroup(0,material);
        pass.setBindGroup(1,group);
        pass.setIndexBuffer(index,'uint16',0,6);
      }
      function bundleFor(parity,relative) {
        const {group,bundles} = history[parity];
        if (!bundles.has(relative)) {
          const start = events.length;
          const builder = device.createRenderBundleEncoder({colorFormats:[format]});
          bind(builder,group);
          builder.drawIndexedIndirect(arena,base+relative);
          const bundle = builder.finish();
          bundles.set(relative,bundle);
          const log = events.slice(start);
          equal(log,[
            {name:'setPipeline',receiver:id(builder),pipeline:id(pipeline)},
            {name:'setBindGroup',receiver:id(builder),slot:0,group:id(material)},
            {name:'setBindGroup',receiver:id(builder),slot:1,group:id(group)},
            {name:'setIndexBuffer',receiver:id(builder),buffer:id(index),format:'uint16',offset:0,size:6},
            {name:'drawIndexedIndirect',receiver:id(builder),args:id(arena),offset:base+relative},
            {name:'finish',receiver:id(builder),bundle:id(bundle)}
          ],'cached command and parity bindings');
          check(retired.every(row => !row.bundles.includes(id(bundle))),'reused retired bundle');
          caches.push({base,width,parity,bundle:id(bundle),log});
        }
        return bundles.get(relative);
      }
      // Offset 24 is an in-bounds zero-initialized second command control.
      // Offset 12 names the zero baseVertex word when testing the count address.
      const inputsByFrame = [[0,3,1,0,20],[1,3,0,0,20],[0,3,0,0,20],[1,0,1,0,20],
        [1,3,1,0,20],[0,3,1,0,12],[0,3,1,24,20]];
      for (const [parity,n,count,args,counts] of inputsByFrame) {
        const cached = bundleFor(parity,args);
        const group = history[parity].group;
        let reference;
        for (const mode of ['direct','guest']) {
          queue.writeBuffer(controls,0,new Uint32Array([(base-aligned)/4,n,count,0]));
          const start = events.length;
          const texture = context.getCurrentTexture(), view = texture.createView({format});
          const encoder = device.createCommandEncoder();
          const compute = encoder.beginComputePass({label:'write postCommands'});
          compute.setPipeline(producer);
          compute.setBindGroup(0,inputs);
          compute.dispatchWorkgroups(1);
          compute.end();
          const desc = {label:'present',colorAttachments:[{view,loadOp:'clear',storeOp:'store'}]};
          if (query) desc.timestampWrites = {querySet:query,beginningOfPassWriteIndex:0,endOfPassWriteIndex:1};
          const pass = encoder.beginRenderPass(desc);
          pass.setScissorRect(0,0,1,1);
          if (mode === 'direct') {
            if (counted) {
              bind(pass,group);
              pass.multiDrawIndexedIndirect(arena,base+args,1,arena,base+counts);
            } else pass.executeBundles([cached]);
          } else {
            recorder.record(pass,(scope,borrow) => {
              if (lastScope !== undefined) {
                rejects(() => env.webgpu_active_has_multi_draw(lastScope),'expired caller pass');
                rejects(() => env.webgpu_active_execute_bundle(scope,lastBundle),'expired caller pass resource');
              }
              lastScope = scope;
              lastBundle = borrow(cached);
              guest.present(scope,...[pipeline,material,group,index,arena].map(borrow),BigInt(base),BigInt(args),BigInt(counts),lastBundle);
            });
            rejects(() => env.webgpu_active_has_multi_draw(lastScope),'expired caller pass');
          }
          pass.end();
          encoder.copyTextureToBuffer({texture},{buffer:dst,bytesPerRow:256},[width,1]);
          encoder.copyBufferToBuffer(arena,base,dst,256,24);
          const command = encoder.finish();
          queue.submit([command]);
          await queue.onSubmittedWorkDone();
          events.push({name:'completed',receiver:id(queue)});
          await dst.mapAsync(GPUMapMode.READ);
          const mapped = dst.getMappedRange();
          const pixels = [...new Uint8Array(mapped,0,width*4)];
          const words = [...new Int32Array(mapped,256,6)];
          dst.unmap();
          equal(words,[n,1,0,0,0,count],'postCommands GPU writes');
          const visible = n > 0 && args === 0 && (!counted || (count === 1 && counts === countBytes));
          const expected = Array(width*4).fill(0);
          if (visible) expected.splice(0,4,history[parity].red,0,0,255);
          equal(pixels,expected,'stored sRGB RGBA '+[mode,base,width,parity,n,count,args,counts]);
          if (mode === 'direct') reference = pixels;
          else if (reference) equal(pixels,reference,'same-device direct control');
          const log = events.slice(start);
          const received = name => log.filter(e => e.name === name);
          equal(received('beginRenderPass'),[{name:'beginRenderPass',receiver:id(encoder),pass:id(pass),label:'present',
            view:id(view),load:'clear',store:'store',defaultClear:true,timestamps:query?id(query):null}],'pass descriptor');
          equal(received('beginComputePass').map(e => [e.receiver,e.pass]),[[id(encoder),id(compute)]],'same encoder producer');
          equal(received('dispatchWorkgroups').map(e => [e.receiver,e.x]),[[id(compute),1]],'GPU producer receiver');
          equal(received('end').map(e => e.receiver),[id(compute),id(pass)],'caller pass end');
          if (counted) {
            equal(received('multiDrawIndexedIndirect'),[{name:'multiDrawIndexedIndirect',receiver:id(pass),args:id(arena),
              offset:base+args,max:1,counts:id(arena),countOffset:base+counts}],'native MDI');
            equal(received('setPipeline').map(e => [e.receiver,e.pipeline]),[[id(pass),id(pipeline)]],'accepted pipeline');
            equal(received('setBindGroup').map(e => [e.receiver,e.slot,e.group]),[[id(pass),0,id(material)],[id(pass),1,id(group)]],'groups');
            equal(received('setIndexBuffer').map(e => [e.receiver,e.buffer,e.offset,e.size]),[[id(pass),id(index),0,6]],'index binding');
            equal(received('executeBundles').length,0,'unexpected bundle');
          } else {
            equal(received('executeBundles'),[{name:'executeBundles',receiver:id(pass),bundles:[id(cached)]}],'cached bundle');
            equal(received('multiDrawIndexedIndirect').length,0,'unexpected MDI');
          }
          equal(received('finish').map(e => [e.receiver,e.command]),[[id(encoder),id(command)]],'caller finish');
          equal(received('submit').map(e => [e.receiver,e.commands]),[[id(queue),[id(command)]]],'single caller submit');
          cases.push({base,width,parity,mode,n,count,args,counts,words,pixels,log});
        }
      }
      equal(caches.filter(c => c.base === base && c.width === width).length,3,'two parity caches and wrong-offset control');
      // An application exception revokes the grant while leaving the pass open.
      // The caller ends and discards this encoder without submitting it.
      const abandonedStart = events.length;
      const encoder = device.createCommandEncoder(), pass = encoder.beginRenderPass({colorAttachments:[
        {view:context.getCurrentTexture().createView({format}),loadOp:'clear',storeOp:'store'}]});
      let late;
      rejects(() => recorder.record(pass,(scope,borrow) => {
        late = borrow;
        env.webgpu_active_execute_bundle(scope,borrow(bundleFor(0,0)));
        throw Error('frame cancelled');
      }), 'frame cancelled');
      rejects(() => late(index),'expired caller pass');
      pass.end();
      const log = events.slice(abandonedStart);
      equal(log.map(e => e.name),['beginRenderPass','executeBundles','end'],'abandonment');
      cancelled.push({base,width,log});
      for (const {texture,bundles} of history) {
        retired.push({base,width,texture:id(texture),bundles:[...bundles.values()].map(id)});
        bundles.clear();
        texture.destroy();
      }
      context.unconfigure();
    }
    dst.destroy();
    arena.destroy();
    controls.destroy();
  }
  const validation = await device.popErrorScope();
  check(!validation,validation?.message);
  equal(errors,[],'uncaptured WebGPU errors');
  query && query.destroy();
  index.destroy();
  lut.destroy();
  gain.destroy();
  return {cases,caches,retired,cancelled,validation:validation ?? null};
}
function rejects(call, text) {
  try { call(); } catch (e) { if (e.message.includes(text)) return; throw e; }
  throw Error('Missing diagnostic: '+text);
}
