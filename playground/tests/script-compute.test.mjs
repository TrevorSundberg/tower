import assert from 'node:assert/strict';
import test from 'node:test';
import {computeScriptBinding} from '../src/script-compute.mjs';
import {openGraphics} from '../src/graphics-imports.mjs';

test('live imports follow checked owners and explicit-selector archives pass the guest name', () => {
  const files = ['app.tower','choice.tower','script.tower','decoy.tower'].map(path => ({path,text:'source of ' + path}));
  const [app,choice,script,decoy] = files;
  let entry, result, request;
  const backend = {
    scriptRoots:() => [script.path],
    configureModules(update) { assert.equal(update.files,files); entry = update.entry; },
    compileComputeSymbol(source, options) { request = {source,...options}; return result; },
  };
  const context = {memory:() => new TextEncoder().encode('\0archived_symbol\0')};
  const binding = computeScriptBinding(backend,files,app.path);
  result = {status:'ready',selectorFile:choice.path,declarationFile:decoy.path};
  assert.equal(binding.compile(files,context,0,3,23).status,'error');
  assert.equal(binding.root,undefined);
  result = {...result,declarationFile:script.path};
  assert.equal(binding.compile(files,context,0,3,23), result);
  assert.equal(entry,app.path);
  assert.deepEqual(request,{source:app.text,symbol:'selected_compute',indexedStorage:{group:3,binding:23},locate:true});
  assert.equal(binding.root,script.path);
  assert.equal(binding.compile(files,context,0,3,23),result);
  assert.equal(request.source,choice.text);
  assert.equal(entry,choice.path);
  assert.throws(() => binding.compile(files,context,1,3,23), /null name/);
  const saved = computeScriptBinding(backend,files,app.path,choice.path);
  assert.throws(() => saved.compile(files,context,0,3,23), /guest compute string/);
  assert.equal(saved.compile(files,context,1,1,7),result);
  assert.deepEqual(request,{source:choice.text,symbol:'archived_symbol',indexedStorage:{group:1,binding:7},locate:false});
});

test('a keyed request compiles only the checked producer module and rejects a different owner', () => {
  const files = ['app','blue','red'].map(path => ({path,text:path}));
  const sourceMap = {files:files.map(({path},i) => ({path,base:10*i,length:path.length}))};
  const application = {sourceMap,computeProducers:[{offset:20,symbol:'paint'},{offset:10,symbol:'shade'}]};
  let entry, returned;
  const backend = {
    scriptRoots:() => ['blue','red'],
    configureModules(update) { entry = update.entry; },
    compileShader(source,{entry:symbol,stage,indexedStorage,workgroupSize}) {
      assert.equal(source,entry);
      assert.equal(symbol,source === 'red' ? 'paint' : 'shade');
      assert.equal(stage,'compute');
      assert.deepEqual(indexedStorage,{group:3,binding:23});
      assert.deepEqual(workgroupSize,[1,1,1]);
      return {status:'ready',declarationFile:returned};
    },
  };
  const binding = computeScriptBinding(backend,files,'app',undefined,application);
  const compile = key => binding.compile(files,null,key,3,23,true);
  returned = 'red';
  assert.equal(compile(1).status,'ready');
  assert.equal(compile(2).status,'error');
  assert.equal(compile(0).status,'error');
  assert.equal(binding.root,'red');
  returned = 'blue';
  assert.equal(compile(2).status,'ready');
  assert.equal(binding.root,'blue');
});

test('owned compute readbacks drain a refused batch before the next accepted batch', async t => {
  let nextByte = 0, reject = false, depth = 0;
  const buffers = [], pipeline = {getBindGroupLayout:index => ({index})};
  const device = {
    lost:new Promise(() => {}), queue:{submit() {}, async onSubmittedWorkDone() {}},
    pushErrorScope() { ++depth; },
    async popErrorScope() { assert.ok(depth > 0); --depth; if (reject) { reject = false; return {message:'refused batch'}; } },
    createShaderModule:() => ({}), createComputePipelineAsync:async () => pipeline,
    createCommandEncoder:() => ({beginComputePass:() => ({setPipeline:p => assert.equal(p,pipeline),end() {}}),finish:() => ({})}),
    createBuffer() {
      const data = Uint8Array.of(++nextByte);
      const buffer = {mapped:0,destroyed:0, async mapAsync() { ++this.mapped; }, unmap() {},
        getMappedRange:() => data.buffer, destroy() { ++this.destroyed; }};
      buffers.push(buffer);
      return buffer;
    },
    destroy() {},
  };
  const oldNavigator = Object.getOwnPropertyDescriptor(globalThis,'navigator');
  Object.defineProperty(globalThis,'navigator',{configurable:true,value:{gpu:{requestAdapter:async () =>
    ({features:new Set(),requestDevice:async () => device})}}});
  t.after(() => Object.defineProperty(globalThis,'navigator',oldNavigator));
  const oldMode = Object.getOwnPropertyDescriptor(globalThis,'GPUMapMode');
  Object.defineProperty(globalThis,'GPUMapMode',{configurable:true,value:{READ:1}});
  t.after(() => { if (oldMode) Object.defineProperty(globalThis,'GPUMapMode',oldMode); else delete globalThis.GPUMapMode; });
  const session = await openGraphics([]);
  const api = session.imports, dev = api.browser_device.wasm();
  const shader = api.webgpu_device_shader_module({memory:() => Uint8Array.of(0,65)},dev,1,1);
  const request = api.webgpu_request_compute.wasm(dev,shader);
  await new Promise(resolve => setImmediate(resolve));
  assert.equal(api.webgpu_request_status.wasm(request),1);
  const resident = api.webgpu_take_compute_pipeline.wasm(request);
  api.webgpu_release_request.wasm(request);
  function submit() {
    const encoder = api.webgpu_device_encoder.wasm(dev), pass = api.webgpu_encoder_compute.wasm(encoder);
    api.webgpu_compute_pipeline.wasm(pass,resident);
    assert.ok(api.webgpu_compute_layout.wasm(resident,3));
    api.webgpu_compute_end.wasm(pass);
    const buffer = api.webgpu_device_buffer.wasm(dev,1,1,false);
    api.browser_readback.wasm(buffer);
    api.webgpu_queue_submit.wasm(api.webgpu_device_queue.wasm(dev),api.webgpu_encoder_finish.wasm(encoder));
    api.browser_capture.wasm();
  }
  try {
    assert.deepEqual(await session.readSubmission(submit),[Uint8Array.of(1)]);
    reject = true;
    await assert.rejects(session.readSubmission(submit), /refused batch/);
    assert.deepEqual(await session.readSubmission(submit),[Uint8Array.of(3)]);
    assert.deepEqual(buffers.map(b => [b.mapped,b.destroyed]),[[1,1],[0,1],[1,1]]);
    api.webgpu_release_compute_pipeline.wasm(resident);
  } finally { await session.finish(false); }
  assert.equal(depth,0);
});
