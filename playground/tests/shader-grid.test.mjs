import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import test from 'node:test';
import {shaderRequests} from '../src/shader-assets.mjs';
import {moduleKey} from '../src/shader-package.mjs';

test('compute workgroup size participates in the module key with the compiler and sources held fixed', async () => {
  const root = new URL('../../scaffolding/examples/shader_compute/', import.meta.url);
  const source = {path:'transforms.tower', text:await readFile(new URL('transforms.tower', root), 'utf8')};
  const descriptor = JSON.parse(await readFile(new URL('grid/mix_word.shader.json', root), 'utf8'));
  const request = value => shaderRequests([source, {path:'webgpu/mix_word.shader.json', text:JSON.stringify(value)}])[0];
  const key = ({path, stages}) => moduleKey('compiler', 'sources', path, stages);

  const tiled = await key(request(descriptor));
  assert.deepEqual(request(descriptor).stages[0].workgroupSize, [8,8,1]);
  descriptor.stages[0].workgroupSize = [1,1,1];
  assert.notEqual(await key(request(descriptor)), tiled);
  descriptor.stages[0].workgroupSize = [8,8,1];
  assert.equal(await key(request(descriptor)), tiled);
  assert.throws(() => request(descriptor.stages), /version 2/);

  delete descriptor.stages[0].workgroupSize;
  assert.deepEqual(request(descriptor.stages).stages, [
    {source:source.path, stage:'compute', entry:'mix_word', deviceEntry:'main', binding:0, flipY:true},
  ]);
});

test('indexed word storage requires its target, shape and both descriptor coordinates', async () => {
  const root = new URL('../../scaffolding/examples/shader_compute/indexed/', import.meta.url);
  const input = {path:'words.tower', text:await readFile(new URL('words.tower', root), 'utf8')};
  const descriptor = JSON.parse(await readFile(new URL('words.shader.json', root), 'utf8'));
  const request = value => shaderRequests([input, {path:'words.shader.json', text:JSON.stringify(value)}])[0];
  const key = () => moduleKey('compiler', 'sources', 'words.wgsl', request(descriptor).stages);
  const stage = descriptor.stages[0];
  const original = await key();
  assert.deepEqual(request(descriptor).stages[0].indexedStorage, {group:3, binding:23});
  for (const [group,binding] of [[1,23],[3,7],[1,7],[0,0]]) {
    stage.indexedStorage = {group, binding};
    assert.notEqual(await key(), original);
  }
  for (const storage of [{group:-1,binding:0},{group:0,binding:2**32},{binding:23},null]) {
    stage.indexedStorage = storage;
    assert.throws(() => request(descriptor), /indexed compute/);
  }
  stage.indexedStorage = {group:3,binding:23};
  assert.equal(await key(), original);
  for (const change of [{graphicsApi:'vulkan'},{applicationTarget:'x86_64-pc-linux-gnu'},{version:2}])
    assert.throws(() => request({...descriptor,...change}));
  for (const change of [{workgroupSize:[8,8,1]},{workgroupSize:undefined},{stage:'fragment'},{binding:0}])
    assert.throws(() => request({...descriptor, stages:[{...stage,...change}]}), /indexed compute/);
});
