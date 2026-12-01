// Drive the published worker and observe the WebGPU calls in its realm.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFile, writeFile, mkdir} from 'node:fs/promises';
import {join} from 'node:path';
import {chromium} from '../../../playground/node_modules/playwright/index.mjs';

const [site, reference, output, mode] = process.argv.slice(2);
if (!output || (mode && !['parent','stock','location15','baseline'].includes(mode)))
  throw Error('Usage: node first_instance.mjs SITE MERGED_NATIVE_DIRECTORY OUTPUT [parent|stock|location15|baseline]');
const baseline = mode === 'baseline';
const main = await readFile(new URL('first_instance.tower', import.meta.url), 'utf8');
const stageRoot = new URL('../../examples/shader_indirect/shaders/', import.meta.url);
const location = mode === 'location15' ? 15 : 0;
const vertex = await readFile(new URL(location ? 'location_vertex.tower' : 'instance_vertex.tower', stageRoot), 'utf8');
const fragment = location ? await readFile(new URL('location_fragment.tower', stageRoot), 'utf8') : null;
await mkdir(output, {recursive:true});
const browser = await chromium.launch({args:['--enable-unsafe-webgpu','--enable-webgpu-developer-features',
  '--ignore-gpu-blocklist','--enable-features=Vulkan','--disable-vulkan-surface','--use-angle=vulkan']});

function observe(baseline) {
  const trace = {direct:0, indirect:0, completion:0};
  const request = GPUAdapter.prototype.requestDevice;
  GPUAdapter.prototype.requestDevice = async function(options) {
    trace.adapterFeatures = Array.from(this.features).sort();
    if (baseline) {
      trace.workerRequestedFeatures = options?.requiredFeatures ?? [];
      options = {...options, requiredFeatures:trace.workerRequestedFeatures.filter(f => f !== 'indirect-first-instance')};
    }
    trace.requestedFeatures = options?.requiredFeatures ?? [];
    const device = await request.call(this, options);
    trace.deviceFeatures = Array.from(device.features).sort();
    const info = device.adapterInfo;
    trace.adapter = Object.fromEntries(['vendor','architecture','device','description','driver','backend','isFallbackAdapter']
      .map(key => [key,info[key]]));
    return device;
  };
  let scissor;
  if (baseline) {
    trace.directArguments = [];
    trace.indirectDraws = [];
    trace.dispatches = [];
    trace.scopes = [];
    const setScissor = GPURenderPassEncoder.prototype.setScissorRect;
    GPURenderPassEncoder.prototype.setScissorRect = function(...args) {
      scissor = args;
      return setScissor.apply(this,args);
    };
    const dispatch = GPUComputePassEncoder.prototype.dispatchWorkgroups;
    GPUComputePassEncoder.prototype.dispatchWorkgroups = function(...args) {
      trace.dispatches.push(args);
      return dispatch.apply(this,args);
    };
    const stack = [];
    const push = GPUDevice.prototype.pushErrorScope, pop = GPUDevice.prototype.popErrorScope;
    GPUDevice.prototype.pushErrorScope = function(filter) {
      push.call(this,filter);
      const scope = {filter};
      trace.scopes.push(scope);
      stack.push(scope);
    };
    GPUDevice.prototype.popErrorScope = async function() {
      const scope = stack.pop();
      const error = await pop.call(this);
      scope.error = error ? error.message : null;
      return error;
    };
  }
  for (const [name, key] of [['draw','direct'],['drawIndirect','indirect']]) {
    const method = GPURenderPassEncoder.prototype[name];
    GPURenderPassEncoder.prototype[name] = function(...args) {
      ++trace[key];
      if (baseline && name === 'draw') trace.directArguments.push(args);
      if (baseline && name === 'drawIndirect') trace.indirectDraws.push({offset:args[1],scissor});
      return method.apply(this,args);
    };
  }
  const done = GPUQueue.prototype.onSubmittedWorkDone;
  GPUQueue.prototype.onSubmittedWorkDone = async function() { await done.call(this); ++trace.completion; };
  const map = GPUBuffer.prototype.getMappedRange;
  GPUBuffer.prototype.getMappedRange = function(...args) {
    const range = map.apply(this,args);
    if (this.usage & GPUBufferUsage.MAP_READ) trace.packet = Array.from(new Uint8Array(range));
    return range;
  };
  const send = self.postMessage.bind(self);
  self.postMessage = (data,...args) => send({...data,trace},...args);
}

try {
  const page = await browser.newPage();
  await page.route('**/graphics-worker.js', async route => {
    const response = await route.fetch();
    await route.fulfill({response, body:'(' + observe.toString() + ')(' + baseline + ');\n' + await response.text()});
  });
  await page.goto(new URL('capabilities.json',site).href);
  const cases = baseline ? ['direct3','mixed1','mixed3'] :
    mode === 'parent' ? ['stock','signature'] : mode === 'stock' ? ['stock'] : ['stock','direct1','mixed1','direct3','mixed3'];
  if (location) cases.push('mismatch');
  let adapter;
  for (const which of cases) {
    if (!baseline && which === 'mixed3' && !adapter.adapterFeatures.includes('indirect-first-instance')) {
      await writeFile(join(output,'unsupported.json'),JSON.stringify({which,adapter:adapter.adapter,features:adapter.adapterFeatures}));
      console.log('Unsupported nonzero indirect first instance on selected adapter');
      process.exitCode = 2;
      continue;
    }
    const result = await page.evaluate(async ({main,vertex,fragment,which}) => {
      const json = async path => (await fetch(path)).json();
      const stock = (await json('examples.json')).find(example => example.id === 'example:gpu_indirect');
      const names = await json('builtins.json');
      const builtins = Object.fromEntries(await Promise.all(names.map(async name =>
        [name,await (await fetch(name + '.tower')).text()])));
      const files = stock.files;
      if (which !== 'stock') {
        files.find(file => file.path === 'flat_vertex.tower').text = vertex;
        if (fragment && which !== 'mismatch') files.find(file => file.path === 'flat_fragment.tower').text = fragment;
        if (which !== 'signature') {
          let text = main;
          if (which.endsWith('1')) text = text.replace('instances: u32 = 3','instances: u32 = 1')
            .replace('indirect_base: u32 = 7','indirect_base: u32 = 0');
          if (which.startsWith('direct')) text = text.replace('use_indirect = true','use_indirect = false');
          files.find(file => file.path === 'main.tower').text = text;
        }
      }
      const worker = new Worker('./graphics-worker.js',{type:'module'});
      try {
        const started = performance.now();
        const reply = await new Promise((resolve,reject) => {
          const timer = setTimeout(() => reject(Error('Graphics worker timed out')),90000);
          worker.onerror = event => { clearTimeout(timer); reject(Error(event.message)); };
          worker.onmessage = ({data}) => {
            if (!data.draining) { clearTimeout(timer); resolve(data); }
          };
          worker.postMessage({files,entry:'main.tower',library:'.tower',builtins,cacheable:true,inputs:{}});
        });
        const workerMs = performance.now() - started;
        if (reply.error) return {error:reply.error,trace:reply.trace,workerMs};
        const {bitmap,trace,summary} = reply;
        const canvas = new OffscreenCanvas(bitmap.width,bitmap.height);
        const ctx = canvas.getContext('2d');
        ctx.drawImage(bitmap,0,0);
        bitmap.close();
        const pixels = ctx.getImageData(0,0,canvas.width,canvas.height).data;
        return {trace,summary,workerMs,shaders:reply.compiled.shaders,pixels:new Uint8Array(pixels.buffer).toBase64()};
      } finally { worker.terminate(); }
    }, {main,vertex,fragment,which});
    const {pixels,shaders,...record} = result;
    if (shaders?.[0].varyings) record.varyings = shaders[0].varyings;
    await writeFile(join(output,which+'.json'),JSON.stringify(record,null,2)+'\n');
    if (which === 'signature') {
      assert.match(result.error ?? '',/expected exported fn\(i16, position\*\): void/);
      continue;
    }
    if (which === 'mismatch') {
      assert.match(result.error ?? '',/flat_vertex outputs flat u32 at 15, flat_fragment requires flat u32 at 0/);
      assert.equal(record.trace.direct + record.trace.indirect, 0);
      continue;
    }
    assert.ifError(result.error);
    const trace = result.trace;
    const image = Buffer.from(pixels,'base64'), packet = Buffer.from(trace.packet);
    await writeFile(join(output,which+'.rgba'),image);
    await writeFile(join(output,which+'.bin'),packet);
    await writeFile(join(output,which+'.wgsl'),shaders[0].wgsl);
    assert.equal(trace.completion,1);
    adapter = trace;
    if (which === 'stock') continue;
    assert.match(shaders[0].wgsl,/@builtin\(instance_index\)/);
    const varying = `@location(${location}) @interpolate(flat)`;
    const vertexOutput = shaders[0].wgsl.match(/struct Output_flat_vertex\s*\{([^}]*)\}/);
    assert.ok(vertexOutput?.[1].includes(varying + ' value: u32'));
    assert.ok(shaders[0].wgsl.includes(`@fragment fn flat_fragment(${varying} v1: u32) -> @location(0)`));
    if (location) {
      const contracts = new Map(record.varyings);
      assert.equal(contracts.get('flat_vertex'), 'flat u32 at 15');
      assert.equal(contracts.get('flat_fragment'), 'flat u32 at 15');
    }
    const indirect = which.startsWith('mixed');
    assert.equal(trace.direct,indirect ? 516 : 520);
    assert.equal(trace.indirect,indirect ? 4 : 0);
    if (baseline) {
      const feature = 'indirect-first-instance';
      assert.equal(trace.workerRequestedFeatures.includes(feature),trace.adapterFeatures.includes(feature));
      assert.deepEqual(trace.requestedFeatures,trace.workerRequestedFeatures.filter(f => f !== feature));
      assert.ok(!trace.deviceFeatures.includes(feature));
      assert.deepEqual(trace.dispatches,[[1,1,1]]);
      assert.ok(trace.directArguments.some(([vertices,instances,first,base]) =>
        vertices === 3 && instances === Number(which.at(-1)) && first === 4 && base === 7));
      assert.deepEqual(trace.indirectDraws,indirect ? [2,131,262,391].map(x =>
        ({offset:256,scissor:[x,0,1,450]})) : []);
      assert.deepEqual(trace.scopes.slice(-3).map(s => s.filter),['out-of-memory','internal','validation']);
      assert.ok(trace.scopes.every(s => s.error === null), 'GPU error scope failed or was left open');
    } else if (indirect && which.endsWith('3')) {
      assert.ok(trace.adapterFeatures.includes('indirect-first-instance'));
      assert.ok(trace.requestedFeatures.includes('indirect-first-instance'));
      assert.ok(trace.deviceFeatures.includes('indirect-first-instance'));
    }
    const ref = join(reference,'vk'+which.at(-1));
    if (baseline && which === 'mixed3') {
      // SHA-256 of direct_oracle three-instances-no-indirect, including all four cleared scissors.
      assert.equal(createHash('sha256').update(image).digest('hex'),
        'fd7135da7c435c196f24c239f23827760b3ca146b74ab5c0132c26403ded6ae7', 'Feature-disabled mixed3 RGBA');
    } else {
      assert.ok(image.equals(await readFile(join(ref,'image.rgba'))),which+' RGBA differs from native');
    }
    assert.ok(packet.equals(await readFile(join(ref,'packet.bin'))),which+' packet differs from native');
    console.log(which, image.length, packet.length, trace.adapter);
  }
} finally { await browser.close(); }
