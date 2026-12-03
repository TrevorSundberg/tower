// Browser-side qualification and clocks. The Node receiver holds the CPU packets.
import {openBorrowedGraphics} from './graphics-imports.mjs';
import {openScenePlanes} from './webgpu.mjs';

const names = ['baseline','reuse','explicit'];
const count = 512;

async function open(f, name, depthSlot, owner) {
  const {device,shader,views,width,height} = f;
  if (name !== 'explicit') {
    const session = owner ?? await openBorrowedGraphics(device);
    const record = await openScenePlanes(session,name === 'baseline' ? 'baseline.wasm' : 'scene.wasm');
    const handles = views.map(v => session.borrow(v));
    return {session, handles, record:(pass,values) => record(pass,...values,width,height)};
  }
  const slots = [100,depthSlot,1];
  const empty = device.createBindGroupLayout({entries:[]});
  const layout = device.createBindGroupLayout({entries:[
    ...slots.slice(0,2).map(binding => ({binding,visibility:GPUShaderStage.COMPUTE,texture:{sampleType:'unfilterable-float'}})),
    {binding:1,visibility:GPUShaderStage.COMPUTE,storageTexture:{format:'rgba32float',access:'write-only'}},
  ]});
  const pipeline = await device.createComputePipelineAsync({layout:device.createPipelineLayout({bindGroupLayouts:[empty,layout]}),
    compute:{module:shader,entryPoint:'main'}});
  return {handles:views, record(pass,values) {
    const group = device.createBindGroup({layout, entries:slots.map((binding,i) => ({binding,resource:values[i]}))});
    pass.setPipeline(pipeline);
    pass.setBindGroup(0,device.createBindGroup({layout:empty,entries:[]}));
    pass.setBindGroup(1,group);
    pass.dispatchWorkgroups(2,2,1);
  }};
}

function swapped([color,depth,target]) { return [depth,color,target]; }
function check(value,message) { if (!value) throw Error(message); }
function rejects(fn,pattern) {
  try { fn(); } catch (e) { if (pattern.test(e.message)) return; throw e; }
  throw Error('Expected rejection ' + pattern);
}
async function validation({device,errors}) {
  const error = await device.popErrorScope();
  if (error || errors.length) throw Error(error?.message ?? errors.join('\n'));
}

export async function qualify(f,depthSlot) {
  const {device,views,texture,replay} = f;
  delete device.createShaderModule;
  delete device.createComputePipelineAsync;
  delete device.createBindGroup;
  const nativeLayout = GPUComputePipeline.prototype.getBindGroupLayout;
  const layouts = new WeakMap(), descriptors = new WeakMap();
  const receipts = [], packets = {};
  let layoutCount = 0, groupCount = 0, prepared;
  const modules = new WeakSet([f.shader]);
  device.createShaderModule = function(desc) {
    check(desc.code === f.submitted,'Wrong submitted shader text');
    const module = GPUDevice.prototype.createShaderModule.call(this,desc);
    modules.add(module);
    return module;
  };
  GPUComputePipeline.prototype.getBindGroupLayout = function(index) {
    const layout = nativeLayout.call(this,index);
    layouts.set(layout,{pipeline:this,index});
    layoutCount++;
    return layout;
  };
  device.createComputePipelineAsync = async function(desc) {
    check(modules.has(desc.compute.module) && desc.compute.entryPoint === 'main','Wrong compute entry');
    return prepared = await GPUDevice.prototype.createComputePipelineAsync.call(this,desc);
  };
  device.createBindGroup = function(desc) {
    const group = GPUDevice.prototype.createBindGroup.call(this,desc);
    descriptors.set(group,desc);
    groupCount++;
    return group;
  };
  const make = async (name,session) => {
    const arm = await open(f,name,depthSlot,session);
    return {...arm,name,pipeline:prepared};
  };
  const slots = [100,depthSlot,1];
  async function run(arm,step,variant,expectedCounts,ids=arm.handles,resources=views,after,bindings=slots) {
    const before = [layoutCount,groupCount];
    let lastGroup;
    const packet = await replay(variant, pass => {
      const setPipeline = pass.setPipeline.bind(pass), setGroup = pass.setBindGroup.bind(pass);
      pass.setPipeline = p => { check(p === arm.pipeline,'Wrong pipeline'); setPipeline(p); };
      pass.setBindGroup = (index,g) => {
        if (index === 1) {
          const {layout,entries} = descriptors.get(g);
          if (arm.name !== 'explicit') {
            const source = layouts.get(layout);
            check(source.pipeline === arm.pipeline && source.index === index,'Wrong retrieved layout');
          }
          check(entries.length === slots.length && entries.every((e,i) =>
            e.binding === bindings[i] && e.resource === resources[i]),'Wrong ordered bindings');
          lastGroup = new WeakRef(g);
        } else check(arm.name === 'explicit' && index === 0,'Unexpected group');
        setGroup(index,g);
      };
      arm.record(pass,ids);
      check(lastGroup,'Missing group');
    },false,undefined,after);
    const counts = [layoutCount-before[0],groupCount-before[1]];
    check(counts.every((n,i) => n === expectedCounts[i]),step + ' construction ' + counts);
    packets[arm.name+'/'+step+'/'+variant] = packet;
    receipts.push({arm:arm.name,step,bindings,counts});
    return lastGroup;
  }
  device.pushErrorScope('validation');
  try {
    for (const name of names) {
      const arm = await make(name);
      const fixed = name === 'explicit' ? [0,2] : [1,1];
      await run(arm,'first','ordinary',fixed);
      await run(arm,'second-pass','ordinary',name === 'reuse' ? [0,0] : fixed);
      await run(arm,'swapped','swap',name === 'reuse' ? [0,1] : fixed,swapped(arm.handles),swapped(views));
      await run(arm,'abandon','discard',name === 'reuse' ? [0,1] : fixed);
      const encoder = device.createCommandEncoder(), pass = encoder.beginComputePass();
      const other = swapped(arm.handles);
      for (const varying of [false,true]) {
        const before = [layoutCount,groupCount];
        for (let i=0; i<count; i++) arm.record(pass,varying && i%2 === 0 ? other : arm.handles);
        const counts = [layoutCount-before[0],groupCount-before[1]];
        const expected = name === 'reuse' ? [0,varying ? count : 0] : fixed.map(n => n*count);
        check(counts.every((n,i) => n === expected[i]),name + ' batch construction ' + counts);
        receipts.push({arm:name,varying,count,counts});
      }
      pass.end();
      encoder.finish();
      await arm.session?.finish(false);
    }
    const a = await make('reuse');
    const evicted = await run(a,'before-replacement','ordinary',[1,1]);
    const replacements = [...views], ids = [...a.handles];
    for (const [i,layer] of [1,3,2].entries()) {
      replacements[i] = texture.createView({dimension:'2d',baseArrayLayer:layer,arrayLayerCount:1});
      ids[i] = a.session.borrow(replacements[i]);
      await run(a,'replace-view-'+i,'ordinary',[0,1],ids,replacements);
    }
    // The first encoder still references its group after a second, abandoned
    // encoder records different inputs and evicts it from the session.
    await run(a,'evict-before-submit','ordinary',[0,2],a.handles,views,() => {
      const pass = device.createCommandEncoder().beginComputePass();
      a.record(pass,swapped(a.handles));
      pass.end();
    });
    // Capture the callback-local handles at the Wasm boundary. Reuse an
    // identical binding in a fresh callback and try the retired handles.
    const api = a.session.imports;
    const getGroup = api.webgpu_plane_pair_group.wasm;
    let groupHandle, pipelineHandle, exchangeSlots = false;
    api.webgpu_plane_pair_group.wasm = (dev,pipe,...args) => {
      pipelineHandle = pipe;
      // The sampled slots have compatible types. Change their declarations
      // independently of the view tuple on the very same pipeline.
      if (exchangeSlots) [args[1],args[3]] = [args[3],args[1]];
      return groupHandle = getGroup(dev,pipe,...args);
    };
    const b = await make('reuse',a.session);
    await run(b,'second-pipeline','ordinary',[1,1]);
    exchangeSlots = true;
    await run(b,'exchange-sampled-slots','swap',[0,1],b.handles,views,undefined,[depthSlot,100,1]);
    exchangeSlots = false;
    await run(b,'restore-sampled-slots','ordinary',[0,1]);
    const stale = groupHandle, releasedPipeline = pipelineHandle;
    const probe = device.createCommandEncoder().beginComputePass();
    a.session.recordComputePass(probe,id => rejects(() => api.webgpu_compute_group.wasm(id,1,stale),/expired/));
    probe.end();
    const c = await make('reuse');
    const closed = await run(c,'second-session','ordinary',[1,1]);
    await run(b,'survivor-hit','ordinary',[0,0]);
    const released = new WeakRef(b.pipeline);
    b.pipeline = undefined;
    api.webgpu_release_compute_pipeline.wasm(releasedPipeline);
    const current = await run(a,'return-to-first-pipeline','ordinary',[1,1]);
    // Close with recorded work still in the caller's encoder, then submit it.
    await run(c,'close-before-submit','ordinary',[0,0],c.handles,views,() => c.session.finish(false));
    const pass = device.createCommandEncoder().beginComputePass();
    rejects(() => c.record(pass,c.handles),/closed/);
    rejects(() => b.record(pass,b.handles),/expired/);
    rejects(() => a.record(pass,c.handles),/expired/);
    pass.end();
    f.retirement = () => ({evicted:!!evicted.deref(),current:!!current.deref(),releasedPipeline:!!released.deref(),closed:!!closed.deref()});
    f.releaseSurvivor = () => a.session.finish(false);
  } finally {
    GPUComputePipeline.prototype.getBindGroupLayout = nativeLayout;
    delete device.createComputePipelineAsync;
    delete device.createShaderModule;
    delete device.createBindGroup;
  }
  await validation(f);
  return {packets,receipts,rejected:['expired group','closed session','released pipeline','foreign views']};
}

// Clock CPU recording on unsubmitted passes. Each arm starts a fresh session
// or explicit pipeline. Rotate and reverse order across measured samples.
export async function measure(f,depthSlot,expected) {
  await f.releaseSurvivor();
  check(crossOriginIsolated,'High-resolution browser clock unavailable');
  const batches = [], gpu = [];
  const {device} = f;
  device.pushErrorScope('validation');
  for (let sample=-1; sample<12; ++sample) {
    const order = sample < 0 ? names : names.map((_,i) => names[(sample+(sample%2 ? 2 : 1)*i)%3]);
    for (const name of order) {
      const before = performance.now();
      const arm = await open(f,name,depthSlot);
      const openMs = performance.now()-before;
      const fixed = arm.handles, other = swapped(fixed);
      const encoder = device.createCommandEncoder(), pass = encoder.beginComputePass();
      const t0 = performance.now();
      arm.record(pass,fixed);
      const t1 = performance.now();
      arm.record(pass,fixed);
      const t2 = performance.now();
      for (let i=0; i<count; ++i) arm.record(pass,fixed);
      const t3 = performance.now();
      for (let i=0; i<count; ++i) arm.record(pass,i%2 ? fixed : other);
      const t4 = performance.now();
      pass.end();
      encoder.finish();
      batches.push({name,sample,count,openMs,firstMs:t1-t0,reuseMs:t2-t1,warmMs:t3-t2,varyMs:t4-t3});
      await arm.session?.finish(false);
    }
  }
  await validation(f);
  if (device.features.has('timestamp-query')) {
    device.pushErrorScope('validation');
    const querySet = device.createQuerySet({type:'timestamp',count:2});
    const resolve = device.createBuffer({size:16,usage:GPUBufferUsage.QUERY_RESOLVE|GPUBufferUsage.COPY_SRC});
    const read = device.createBuffer({size:16,usage:GPUBufferUsage.MAP_READ|GPUBufferUsage.COPY_DST});
    const descriptor = {timestampWrites:{querySet,beginningOfPassWriteIndex:0,endOfPassWriteIndex:1}};
    try {
      for (let sample=0; sample<6; ++sample) {
        for (let i=0; i<names.length; i++) {
          const name = names[(sample+(sample%2 ? 2 : 1)*i)%3];
          const arm = await open(f,name,depthSlot), other = swapped(arm.handles);
          for (const varying of [false,true]) {
            const variant = varying ? 'swap' : 'ordinary';
            const packet = await f.replay(variant, pass => {
              for (let j=0; j<count; j++) arm.record(pass,varying && j%2 ? other : arm.handles);
            },false,descriptor,encoder => {
              encoder.resolveQuerySet(querySet,0,2,resolve,0);
              encoder.copyBufferToBuffer(resolve,0,read,0,16);
            });
            const hash = new Uint8Array(await crypto.subtle.digest('SHA-256',new Uint8Array(packet)));
            const sha256 = Array.from(hash,b => b.toString(16).padStart(2,'0')).join('');
            check(sha256 === expected[variant],'GPU timing packet mismatch');
            await read.mapAsync(GPUMapMode.READ);
            const [begin,end] = new BigUint64Array(read.getMappedRange());
            read.unmap();
            check(end > begin,'Invalid GPU timestamps');
            gpu.push({sample,name,variant,count,ns:Number(end-begin),sha256});
          }
          await arm.session?.finish(false);
        }
      }
      await validation(f);
    } finally { read.destroy(); resolve.destroy(); querySet.destroy(); }
  }
  return {batches,gpu,timestampQuery:device.features.has('timestamp-query')};
}
