import assert from 'node:assert/strict';
import test from 'node:test';
import {setImmediate} from 'node:timers/promises';
import {openBorrowedGraphics, openGraphics} from '../src/graphics-imports.mjs';
import {foreignArgument} from '../src/foreign.mjs';

test('timestamp query sets attach boundaries to the next pass and resolve in order', async t => {
  const passes = [], resolves = [], destroyed = [];
  const encoder = {
    beginRenderPass(descriptor) { passes.push({kind:'render',descriptor}); return {end() {}}; },
    beginComputePass(descriptor) { passes.push({kind:'compute',descriptor}); return {end() {}}; },
    resolveQuerySet(...args) { resolves.push(args); },
  };
  const querySet = {destroy() { destroyed.push('query'); }};
  const device = {
    features:new Set(['timestamp-query']), lost:new Promise(() => {}), queue:{},
    pushErrorScope() {}, popErrorScope:async () => null,
    createCommandEncoder() { return encoder; },
    createQuerySet(descriptor) { assert.deepEqual(descriptor,{type:'timestamp',count:4}); return querySet; },
    createBuffer(descriptor) { return {size:descriptor.size,destroy() { destroyed.push('buffer'); }}; },
    destroy() { destroyed.push('device'); },
  };
  const adapter = {features:new Set(['timestamp-query']), requestDevice:async () => device};
  const previous = Object.getOwnPropertyDescriptor(globalThis, 'navigator');
  Object.defineProperty(globalThis, 'navigator', {configurable:true, value:{gpu:{requestAdapter:async () => adapter}}});
  t.after(() => previous ? Object.defineProperty(globalThis, 'navigator', previous) : delete globalThis.navigator);
  const graphics = await openGraphics([]), api = graphics.imports;
  let finished = false;
  t.after(async () => { if (!finished) { finished = true; await graphics.finish(false); } });
  const dev = api.browser_device.wasm(), command = api.webgpu_device_encoder.wasm(dev);
  api.browser_attach_frame.wasm(1,command);
  const set = api.webgpu_device_timestamps.wasm(dev,4);
  api.webgpu_time_next_pass.wasm(set,0,1);
  const render = api.webgpu_encoder_render.wasm(command,dev,0,0,0);
  api.webgpu_render_end.wasm(render);
  api.webgpu_time_next_pass.wasm(set,2,3);
  const compute = api.webgpu_encoder_compute.wasm(command);
  api.webgpu_compute_end.wasm(compute);
  const destination = api.webgpu_device_buffer.wasm(dev,512,32,false);
  api.webgpu_encoder_resolve_timestamps.wasm(command,set,0,4,destination,0);
  assert.equal(passes.length,2);
  assert.deepEqual(passes[0].descriptor.timestampWrites,
    {querySet,beginningOfPassWriteIndex:0,endOfPassWriteIndex:1});
  assert.deepEqual(passes[1].descriptor.timestampWrites,
    {querySet,beginningOfPassWriteIndex:2,endOfPassWriteIndex:3});
  assert.equal(resolves.length,1);
  assert.equal(resolves[0][0],querySet);
  assert.deepEqual(resolves[0].slice(1,3),[0,4]);
  assert.equal(resolves[0][3].size,32);
  finished = true;
  await graphics.finish(false);
  assert.deepEqual(destroyed,['query','buffer','device']);
});

for (const width of [4, 8]) {
  test(`a resident pipeline supplies the bind group layout with ${width}-byte guest pointers`, async t => {
    const layout = {};
    const pipeline = {getBindGroupLayout(group) {
      assert.equal(this, pipeline);
      assert.equal(group, 0);
      return layout;
    }};
    const buffer = {destroy() {}}, view = {}, sampler = {};
    const texture = {createView:() => view, destroy() {}};
    let expectedEntries = [{binding:1, resource:{buffer, offset:0, size:4}}];
    const device = {
      lost:new Promise(() => {}), queue:{}, pushErrorScope() {}, popErrorScope:async () => null,
      createShaderModule:() => ({}), createRenderPipelineAsync:async () => pipeline,
      createBuffer:() => buffer,
      createTexture(descriptor) {
        assert.equal(descriptor.dimension, '3d');
        assert.equal(descriptor.format, 'rgba8unorm');
        return texture;
      },
      createSampler:() => sampler, destroy() {},
      createBindGroup(descriptor) {
        assert.equal(this, device);
        assert.equal(descriptor.layout, layout);
        assert.deepEqual(descriptor.entries, expectedEntries);
        for (let i=0; i<expectedEntries.length; i++)
          assert.equal(descriptor.entries[i].resource.buffer ?? descriptor.entries[i].resource,
            expectedEntries[i].resource.buffer ?? expectedEntries[i].resource);
        return {};
      },
    };
    const adapter = {features:new Set(), requestDevice:async () => device};
    const previous = Object.getOwnPropertyDescriptor(globalThis, 'navigator');
    Object.defineProperty(globalThis, 'navigator', {configurable:true, value:{gpu:{requestAdapter:async () => adapter}}});
    t.after(() => {
      if (previous) Object.defineProperty(globalThis, 'navigator', previous);
      else delete globalThis.navigator;
    });
    const graphics = await openGraphics([]);
    t.after(() => graphics.finish(false));
    const api = graphics.imports;
    const memory = new Uint8Array(256);
    memory.set(new TextEncoder().encode('\0main\0'));
    const ctx = {memory:() => memory, pointerBytes:width};
    const ptr = n => foreignArgument(n, 'void*', width);
    const dev = ptr(api.browser_device.wasm());
    const shader = ptr(api.webgpu_device_shader_module(ctx, dev, ptr(1), 4));
    const request = ptr(api.webgpu_request_pipeline(ctx, dev, shader, ptr(1), shader, ptr(1), 1, 1, ptr(0), 0));
    await setImmediate();
    assert.equal(api.webgpu_request_status.wasm(request), 1);
    const active = ptr(api.webgpu_take_pipeline.wasm(request));
    api.webgpu_release_request.wasm(request);
    const groupLayout = ptr(api.webgpu_render_layout.wasm(active, 0));
    const uniform = ptr(api.webgpu_device_buffer.wasm(dev, 64, 4, false));
    assert.ok(api.webgpu_device_group.wasm(dev, groupLayout, 1, uniform, 0, 4));
    const volume = api.webgpu_device_texture_3d.wasm(dev,2,2,2,1,6);
    const resources = [uniform, api.webgpu_texture_view.wasm(volume), api.webgpu_device_nearest_sampler.wasm(dev,1)];
    const stride = width === 8 ? 48 : 32, start = 16;
    const rows = new DataView(memory.buffer,start);
    rows.setBigUint64(0,0x100000000n,true);
    rows.setBigUint64(8,16n,true);
    for (const [index, slot] of [30,298,806].entries()) {
      const base = index*stride;
      const field = base+16+width*index;
      if (width === 8) rows.setBigUint64(field,BigInt(resources[index]),true);
      else rows.setUint32(field,Number(resources[index]),true);
      rows.setUint32(base+16+3*width,slot,true);
    }
    expectedEntries = [{binding:30,resource:{buffer,offset:2**32,size:16}},
      {binding:298,resource:view},{binding:806,resource:sampler}];
    const create = (pointer, count) => api.webgpu_device_group_entries(ctx,dev,groupLayout,ptr(pointer),ptr(count));
    assert.ok(create(start,3));
    assert.throws(() => create(memory.length-1,1), /outside guest memory/);
    rows.setUint32(16+width,Number(resources[1]),true);
    assert.throws(() => create(start,3), /exactly one resource/);
    api.webgpu_release_pipeline.wasm(active);
    assert.throws(() => api.webgpu_render_layout.wasm(active, 0), /expired WebGPU handle/);
  });
}

test('compute indirect dispatch forwards the checked record offset to WebGPU', async t => {
  const calls = [];
  const compute = {dispatchWorkgroupsIndirect(buffer, offset) { calls.push({buffer,offset}); }, end() {}};
  const encoder = {beginComputePass:() => compute, finish:() => ({})};
  const buffer = {destroy() {}};
  const device = {
    lost:new Promise(() => {}), queue:{submit() {}, onSubmittedWorkDone:async () => {}},
    pushErrorScope() {}, popErrorScope:async () => null,
    createCommandEncoder:() => encoder,
    createBuffer:() => buffer,
    destroy() {},
  };
  const adapter = {features:new Set(), requestDevice:async () => device};
  const previous = Object.getOwnPropertyDescriptor(globalThis, 'navigator');
  Object.defineProperty(globalThis, 'navigator', {configurable:true, value:{gpu:{requestAdapter:async () => adapter}}});
  t.after(() => {
    if (previous) Object.defineProperty(globalThis, 'navigator', previous);
    else delete globalThis.navigator;
  });
  const graphics = await openGraphics([]);
  const api = graphics.imports;
  const dev = api.browser_device.wasm();
  const command = api.webgpu_device_encoder.wasm(dev);
  const pass = api.webgpu_encoder_compute.wasm(command);
  const indirect = api.webgpu_device_buffer.wasm(dev, 256, 20, false);
  api.webgpu_compute_dispatch_indirect.wasm(pass, indirect, 4);
  api.webgpu_compute_end.wasm(pass);
  api.webgpu_queue_submit.wasm(api.webgpu_device_queue.wasm(dev), api.webgpu_encoder_finish.wasm(command));
  api.browser_capture.wasm();
  assert.deepEqual(calls, [{buffer,offset:4}]);
  await graphics.finish(false);
});

test('frame-owned storage textures retire after submission or on abandoned frame cleanup', async t => {
  const completed = Promise.withResolvers();
  const storage = [];
  const destroyed = [];
  const queue = {submit() {}, onSubmittedWorkDone:() => completed.promise};
  const encoder = {beginRenderPass:() => ({setPipeline() {}, setBindGroup() {}, end() {}}), finish:() => ({})};
  const device = {
    lost:new Promise(() => {}), queue, pushErrorScope() {}, popErrorScope:async () => null,
    createShaderModule:() => ({}), createRenderPipelineAsync:async () => ({getBindGroupLayout:() => ({})}),
    createBindGroup:() => ({}),
    createCommandEncoder:() => encoder, destroy() {},
    createTexture(descriptor) {
      if (descriptor.format === 'rgba8unorm') return {createView:() => ({}), destroy() {}};
      assert.equal(descriptor.format, 'rgba16float');
      const texture = {createView:() => ({}), destroy:() => destroyed.push(texture)};
      storage.push(texture);
      return texture;
    },
  };
  const adapter = {features:new Set(), requestDevice:async () => device};
  const previous = Object.getOwnPropertyDescriptor(globalThis, 'navigator');
  Object.defineProperty(globalThis, 'navigator', {configurable:true, value:{gpu:{requestAdapter:async () => adapter}}});
  t.after(() => {
    if (previous) Object.defineProperty(globalThis, 'navigator', previous);
    else delete globalThis.navigator;
  });
  const graphics = await openGraphics([]);
  const api = graphics.imports;
  const memory = new TextEncoder().encode('\0main\0rgba16float\0');
  const ctx = {memory:() => memory};
  const dev = api.browser_device.wasm();
  const texture = () => api.webgpu_device_texture_2d(ctx,dev,2,2,6,10);
  const first = texture();
  const view = api.webgpu_texture_view.wasm(first);
  const shader = api.webgpu_device_shader_module(ctx,dev,1,4);
  const request = api.webgpu_request_pipeline(ctx,dev,shader,1,shader,1,1,1,0,0);
  await setImmediate();
  const active = api.webgpu_take_pipeline.wasm(request);
  const group = api.webgpu_device_view_group.wasm(dev,api.webgpu_render_layout.wasm(active,1),4,view);
  const target = api.webgpu_device_texture.wasm(dev,2,2,1,16);
  const cmd = api.webgpu_device_encoder.wasm(dev);
  const pass = api.webgpu_encoder_render.wasm(cmd,api.webgpu_texture_view.wasm(target),0,0,0);
  api.webgpu_render_pipeline.wasm(pass,active);
  api.webgpu_render_group.wasm(pass,1,group);
  api.webgpu_render_end.wasm(pass);
  api.webgpu_queue_submit.wasm(api.webgpu_device_queue.wasm(dev),api.webgpu_encoder_finish.wasm(cmd));
  api.browser_capture.wasm();
  assert.throws(() => api.webgpu_texture_view.wasm(first), /expired WebGPU handle/);
  assert.equal(destroyed.length,0);
  texture();
  completed.resolve();
  await setImmediate();
  assert.deepEqual(destroyed,[storage[0]]);
  await graphics.finish(false);
  assert.equal(storage.length,2);
  assert.deepEqual(destroyed,storage);
});

test('cancelling a shared-device session drains its submit and leaves the caller scope and objects live', async t => {
  let complete;
  const completion = new Promise(resolve => { complete = resolve; });
  let waits = 0, retired = 0;
  class GPUBuffer {
    destroy() { assert.fail('destroyed the caller buffer'); }
  }
  class GPUDevice {
    lost = new Promise(() => {});
    queue = {
      submit:commands => assert.deepEqual(commands, ['recorded']),
      onSubmittedWorkDone() { waits++; return completion; },
    };
    createCommandEncoder() { return {finish:() => 'recorded'}; }
    createBuffer() { return {destroy() { retired++; }}; }
    destroy() { assert.fail('destroyed the caller device'); }
    pushErrorScope() { assert.fail('opened a shared session scope'); }
    popErrorScope() { assert.fail('popped the caller scope'); }
  }
  for (const type of [GPUDevice,GPUBuffer]) {
    const previous = Object.getOwnPropertyDescriptor(globalThis,type.name);
    Object.defineProperty(globalThis,type.name,{value:type,configurable:true});
    t.after(() => {
      if (previous) Object.defineProperty(globalThis,type.name,previous);
      else delete globalThis[type.name];
    });
  }
  const wgsl = '// π';
  const encoded = new TextEncoder().encode(wgsl);
  const session = await openBorrowedGraphics(new GPUDevice(), [
    {path:'color.tower',symbol:'color',stage:'fragment',copyBytes:true,wgsl},
  ]);
  const copy = session.imports.tower_shader_color;
  const memory = new Uint8Array(encoded.length + 2).fill(0xa5);
  const ctx = {memory:() => memory};
  assert.equal(copy(ctx,0,0),encoded.length);
  assert.throws(() => copy(ctx,1,encoded.length-1),/exceeds guest buffer/);
  assert.equal(copy(ctx,1,encoded.length),encoded.length);
  assert.deepEqual([...memory],[0xa5,...encoded,0xa5]);
  const buffer = new GPUBuffer(), handle = session.borrow(buffer);
  const api = session.imports;
  const dev = api.browser_device.wasm(), queue = api.webgpu_device_queue.wasm(dev);
  // Borrowing is for binding. A borrowed buffer cannot reach staging cleanup.
  assert.throws(() => api.browser_report_vertex_count.wasm(handle,0), /expired WebGPU handle/);
  const enc = api.webgpu_device_encoder.wasm(dev);
  api.webgpu_device_buffer.wasm(dev,4,16,false);
  api.webgpu_queue_submit.wasm(queue,api.webgpu_encoder_finish.wasm(enc));
  // Failure before capture. No later queue wait should include other submits.
  const finish = session.finish(false);
  assert.throws(() => copy(ctx,1,encoded.length), /closed/);
  assert.throws(() => session.borrow(buffer), /closed/);
  assert.throws(() => api.browser_device.wasm(), /closed/);
  await setImmediate();
  assert.equal(retired,0);
  complete();
  await finish;
  assert.equal(retired,1);
  assert.equal(waits,1);
});

test('caller recordings expire independently of external buffers and drain the reported submission', async t => {
  const completion = Promise.withResolvers();
  let destroyed = 0, ended = 0, waits = 0;
  class GPUBuffer {}
  class GPUTextureView {}
  class GPUSampler {}
  class GPUCommandEncoder {
    beginRenderPass({colorAttachments:[attachment]}) {
      assert.equal(attachment.view,view);
      return {end() { ended++; }};
    }
    finish() { assert.fail('guest finished the caller encoder'); }
  }
  class GPUDevice {
    lost = new Promise(() => {});
    queue = {onSubmittedWorkDone() { waits++; return completion.promise; }};
    createBuffer() { return {destroy() { destroyed++; }}; }
  }
  for (const type of [GPUBuffer,GPUTextureView,GPUSampler,GPUCommandEncoder,GPUDevice]) {
    const previous = Object.getOwnPropertyDescriptor(globalThis,type.name);
    Object.defineProperty(globalThis,type.name,{value:type,configurable:true});
    t.after(() => previous ? Object.defineProperty(globalThis,type.name,previous) : delete globalThis[type.name]);
  }
  const encoder = new GPUCommandEncoder(), view = new GPUTextureView();
  const session = await openBorrowedGraphics(new GPUDevice()), api = session.imports;
  const device = api.browser_device.wasm();
  const begin = api.webgpu_recording_render.wasm, end = api.webgpu_render_end.wasm;
  assert.throws(() => session.borrow(encoder),/Expected a GPUBuffer/);
  const externalView = session.borrow(view);
  assert.throws(() => api.webgpu_encoder_finish.wasm(externalView),/expired/);
  assert.throws(() => session.openRecording(encoder,new GPUBuffer()),/GPUTextureView/);

  const first = session.openRecording(encoder,view);
  assert.throws(() => session.openRecording(encoder,view),/already in use/);
  assert.throws(() => api.webgpu_encoder_finish.wasm(first.handle),/expired/);
  assert.throws(() => api.webgpu_queue_submit.wasm(device,first.handle),/Caller recording/);
  const abandonedPass = begin(BigInt(first.handle),1,0,0);
  assert.throws(() => begin(first.handle,1,0,0),/expired/);
  assert.throws(() => first.submitted(),/must be ended/);
  assert.throws(() => api.browser_capture.wasm(),/Caller recording/);
  api.webgpu_device_buffer.wasm(device,64,16,false);
  await first.abandon();
  assert.equal(ended,1);
  assert.equal(waits,0);
  assert.equal(destroyed,1);
  const second = session.openRecording(new GPUCommandEncoder(),view);
  assert.throws(() => begin(first.handle,1,0,0),/expired/);
  assert.throws(() => end(abandonedPass),/expired/);
  assert.throws(() => first.abandon(),/closed/);
  const pass = begin(second.handle,1,0,0);
  assert.throws(() => api.webgpu_render_index_buffer.wasm(pass,externalView,0,0,4),/Expected a GPUBuffer/);
  end(pass);
  assert.throws(() => end(pass),/expired/);
  const owned = api.webgpu_device_buffer.wasm(device,64,16,false);
  const submitted = second.submitted();
  assert.throws(() => api.webgpu_buffer_unmap.wasm(owned),/expired/);
  const finish = session.finish(false);
  assert.throws(() => begin(second.handle,1,0,0),/closed/);
  await setImmediate();
  assert.equal(waits,1);
  assert.equal(destroyed,1);
  completion.resolve();
  await Promise.all([submitted,finish]);
  assert.equal(destroyed,2);
});

test('prepared view registrations retire independently and tolerate release after finish', async t => {
  class GPUDevice { lost = new Promise(() => {}); }
  class GPUTextureView {}
  class GPUTexture { createView() { return new GPUTextureView(); } }
  class GPUBuffer {}
  class GPUCommandEncoder { beginRenderPass() { return {end() {}}; } }
  for (const type of [GPUDevice,GPUTextureView,GPUTexture,GPUBuffer,GPUCommandEncoder]) {
    const previous = Object.getOwnPropertyDescriptor(globalThis,type.name);
    Object.defineProperty(globalThis,type.name,{value:type,configurable:true});
    t.after(() => previous ? Object.defineProperty(globalThis,type.name,previous) : delete globalThis[type.name]);
  }
  const session = await openBorrowedGraphics(new GPUDevice());
  const texture = new GPUTexture();
  const select = id => session.imports.webgpu_borrow_layer_view.wasm(id,0,0,1,false);
  const a = session.prepareTextureViews(texture,select);
  const b = session.prepareTextureViews(texture,select);
  const legacy = session.borrowTextureViews(texture,select);
  // A registered view reaches the buffer type check. A revoked ID fails lookup.
  const recording = session.openRecording(new GPUCommandEncoder(),texture.createView());
  const passId = session.imports.webgpu_recording_render.wasm(recording.handle,1,0,0);
  const probe = (id, expected) => assert.throws(() =>
    session.imports.webgpu_render_index_buffer.wasm(passId,id,0,0,4),expected);
  a.release();
  a.release();
  probe(a.views[0],/expired WebGPU handle/);
  probe(b.views[0],/Expected a GPUBuffer/);
  probe(legacy[0],/Expected a GPUBuffer/);
  await recording.abandon();
  await session.finish(false);
  b.release();
  b.release();
  await assert.rejects(session.finish(false),/session is closed/);
});
