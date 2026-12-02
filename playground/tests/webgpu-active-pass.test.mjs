import test from 'node:test';
import assert from 'node:assert/strict';
import {createCallerPassRecorder} from '../src/graphics-imports.mjs';

test('caller pass capabilities expire on return, cancellation and across recorders', t => {
  class GPUDevice { features = new Set(); }
  class GPURenderPassEncoder { executeBundles(bundles) { assert.deepEqual(bundles,[bundle]); } }
  class GPURenderBundle {}
  class GPUBuffer {}
  class GPURenderPipeline {}
  class GPUBindGroup {}
  for (const type of [GPUDevice,GPURenderPassEncoder,GPURenderBundle,GPUBuffer,GPURenderPipeline,GPUBindGroup]) {
    const prior = Object.getOwnPropertyDescriptor(globalThis,type.name);
    Object.defineProperty(globalThis,type.name,{value:type,configurable:true});
    t.after(() => prior ? Object.defineProperty(globalThis,type.name,prior) : delete globalThis[type.name]);
  }
  const device = new GPUDevice(), pass = new GPURenderPassEncoder(), bundle = new GPURenderBundle();
  const a = createCallerPassRecorder(device), b = createCallerPassRecorder(device);
  const api = a.imports, execute = api.webgpu_active_execute_bundle.wasm;
  assert.deepEqual(Object.keys(api).sort(),['webgpu_active_execute_bundle','webgpu_active_group','webgpu_active_has_multi_draw',
    'webgpu_active_index_buffer','webgpu_active_multi_draw_indexed_indirect','webgpu_active_pipeline']);
  assert.throws(() => a.record({},() => {}),/GPURenderPassEncoder/);
  let oldScope,oldHandle,late;
  assert.throws(() => a.record(pass,(scope,borrow) => {
    oldScope = scope;
    late = borrow;
    oldHandle = borrow(bundle);
    execute(scope,oldHandle);
    assert.throws(() => borrow(device),/Expected a caller/);
    assert.throws(() => execute(scope,borrow(new GPUBuffer())),/Expected a caller GPURenderBundle/);
    assert.throws(() => execute(scope,0),/Unregistered/);
    assert.throws(() => a.record(pass,() => {}),/already active/);
    assert.equal(api.webgpu_active_has_multi_draw.wasm(scope),0);
    assert.throws(() => api.webgpu_active_multi_draw_indexed_indirect.wasm(scope,0,0,1,0,20),/device requires/);
    b.record(pass,(other,register) => {
      assert.throws(() => execute(other,oldHandle),/expired caller pass/);
      assert.throws(() => execute(scope,register(bundle)),/expired caller pass resource/);
    });
    throw Error('cancel frame');
  }),/cancel frame/);
  assert.throws(() => late(bundle),/expired caller pass/);
  a.record(pass,(scope,borrow) => {
    assert.throws(() => execute(oldScope,oldHandle),/expired caller pass/);
    assert.throws(() => execute(scope,oldHandle),/expired caller pass resource/);
    execute(BigInt(scope),BigInt(borrow(bundle)));
  });
  assert.throws(() => execute(oldScope,oldHandle),/expired caller pass/);
});
