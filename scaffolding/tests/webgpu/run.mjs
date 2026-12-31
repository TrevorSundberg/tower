// Checks of the browser provider (library/graphics/providers/webgpu_browser.tower) on a real WebGPU
// device. gpu-browser.mjs starts the browser and chooses the device. Every check gets a page of its
// own, because it replaces methods of WebGPU to see which calls arrive.
// Usage: node run.mjs BUILD
// BUILD has the programs NAME.wasm of this folder, and vertex.wgsl and fragment.wgsl.
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {browserOptions, browsers, chooseAdapter, readPicture, usesLine} from '../../../playground/tests/browser/gpu-browser.mjs';

// Draws with a uniform, a texture with three dimensions and a sampler in one group, then once more
// with another uniform while the first frame is still under way.
async function observe({format, negative}) {
  const {openGraphics} = await import('/playground/src/graphics-imports.mjs');
  async function load(name) {
    const response = await fetch(name);
    if (!response.ok) throw Error(name + ' HTTP ' + response.status);
    return new Uint8Array(await response.arrayBuffer());
  }
  const [wasm, vertex, fragment] = await Promise.all(['/build/mixed_group.wasm',
    '/scaffolding/examples/shader_fragment/webgpu/shaders/triangle.wgsl', '/scaffolding/tests/webgpu/mixed_group_fragment.wgsl'].map(load));
  const trace = {events:[], raw:[]};
  const ids = new WeakMap(), reads = [];
  let serial = 0;
  function id(object) {
    if (!ids.has(object)) ids.set(object, ++serial);
    return ids.get(object);
  }
  function event(name, receiver, fields = {}) {
    trace.events.push({name, owner:id(receiver), ...fields});
  }
  function wrap(type, method, handler) {
    const original = type.prototype[method];
    type.prototype[method] = function(...args) { return handler(this, args, () => original.apply(this, args)); };
  }
  let device, target, canvasImage, completed = 0, release;
  const firstFrame = new Promise(resolve => { release = resolve; });
  wrap(GPUAdapter, 'requestDevice', async (adapter, _, call) => {
    device = await call();
    trace.device = id(device);
    trace.queue = id(device.queue);
    return device;
  });
  wrap(GPUDevice, 'createTexture', (dev, [d], call) => {
    const t = call();
    event('texture', dev, {result:id(t), descriptor:d, format:t.format});
    if (d.usage & GPUTextureUsage.RENDER_ATTACHMENT) target = t;
    return t;
  });
  wrap(GPUTexture, 'createView', (texture, [d], call) => {
    const view = call();
    event('view', texture, {result:id(view), format:d?.format ?? texture.format});
    return view;
  });
  wrap(GPUDevice, 'createBuffer', (dev, [d], call) => {
    const buffer = call();
    event('buffer', dev, {result:id(buffer), descriptor:d});
    return buffer;
  });
  wrap(GPUDevice, 'createSampler', (dev, [d], call) => {
    const sampler = call();
    event('sampler', dev, {result:id(sampler), descriptor:d});
    return sampler;
  });
  wrap(GPUQueue, 'writeTexture', (queue, [dst,bytes,layout,extent], call) => {
    event('upload', queue, {texture:id(dst.texture), bytes:[...bytes], layout, extent});
    return call();
  });
  wrap(GPUDevice, 'createRenderPipelineAsync', async (dev, [d], call) => {
    const format = d.fragment.targets[0].format;
    try {
      const p = await call();
      event('pipeline', dev, {result:id(p), format});
      return p;
    } catch (error) {
      event('rejected', dev, {format, error:error.message});
      throw error;
    }
  });
  wrap(GPURenderPipeline, 'getBindGroupLayout', (p, [index], call) => {
    const layout = call();
    event('layout', p, {index, result:id(layout)});
    return layout;
  });
  wrap(GPUDevice, 'createBindGroup', (dev, [d], call) => {
    const group = call();
    event('group', dev, {result:id(group), layout:id(d.layout), entries:d.entries.map(({binding,resource}) =>
      ({binding, resource:id(resource.buffer ?? resource), offset:resource.offset, size:resource.size}))});
    return group;
  });
  wrap(GPUCommandEncoder, 'beginRenderPass', (encoder, [d], call) => {
    const pass = call();
    event('pass', encoder, {view:id(d.colorAttachments[0].view), result:id(pass)});
    return pass;
  });
  wrap(GPURenderPassEncoder, 'setPipeline', (pass, [p], call) => { event('bindPipeline', pass, {pipeline:id(p)}); return call(); });
  wrap(GPURenderPassEncoder, 'setBindGroup', (pass, [index,g], call) => { event('bindGroup', pass, {index, group:id(g)}); return call(); });
  wrap(GPURenderPassEncoder, 'draw', (pass, args, call) => { event('draw', pass, {args}); return call(); });
  wrap(GPUCanvasContext, 'configure', (ctx, [d], call) => {
    event('canvas', ctx, {format:d.format, alpha:d.alphaMode, device:id(d.device)});
    return call();
  });
  wrap(GPUCanvasContext, 'getCurrentTexture', (ctx, _, call) => {
    const t = call();
    event('surface', ctx, {result:id(t), format:t.format});
    return t;
  });
  wrap(GPUCommandEncoder, 'copyTextureToTexture', (encoder, [src,dst], call) => {
    event('present', encoder, {src:id(src.texture), dst:id(dst.texture)});
    return call();
  });
  wrap(GPUCommandEncoder, 'finish', (encoder, _, call) => {
    const command = call();
    event('finish', encoder, {result:id(command)});
    return command;
  });
  wrap(GPUQueue, 'submit', (queue, [commands], call) => {
    const result = call();
    event('submit', queue, {commands:commands.map(id)});
    if (!target) return result;
    const texture = target;
    target = null;
    // A separate submission can read a fresh attachment after an invalid draw.
    const pitch = Math.ceil(texture.width * 4 / 256) * 256;
    const buffer = device.createBuffer({size:pitch*texture.height, usage:GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ});
    const encoder = device.createCommandEncoder();
    encoder.copyTextureToBuffer({texture}, {buffer, bytesPerRow:pitch}, [texture.width,texture.height]);
    queue.submit([encoder.finish()]);
    reads.push((async () => {
      try {
        await buffer.mapAsync(GPUMapMode.READ);
        const bytes = new Uint8Array(buffer.getMappedRange()), rows = [];
        for (let y = 0; y < texture.height; ++y) rows.push(...bytes.subarray(y*pitch, y*pitch + texture.width*4));
        event('map', buffer, {texture:id(texture), pitch});
        buffer.unmap();
        return rows;
      } finally { buffer.destroy(); }
    })());
    return result;
  });
  wrap(GPUQueue, 'onSubmittedWorkDone', async (queue, _, call) => {
    const frame = ++completed;
    await call();
    event('completed', queue, {frame});
    if (!negative && frame === 1) await firstFrame;
    event('notified', queue, {frame});
  });
  for (const type of [GPUTexture, GPUBuffer]) wrap(type, 'destroy', (resource, _, call) => {
    event('destroy', resource); return call();
  });
  wrap(OffscreenCanvas, 'transferToImageBitmap', (_, args, call) => {
    const image = call();
    if (!canvasImage) canvasImage = createImageBitmap(image);
    return image;
  });
  function present(image) {
    const canvas = document.body.appendChild(document.createElement('canvas'));
    canvas.width = image.width;
    canvas.height = image.height;
    canvas.getContext('bitmaprenderer').transferFromImageBitmap(image);
  }
  const graphics = await openGraphics([]);
  let api, success = false;
  const memory = () => new Uint8Array(api.memory.buffer);
  const cstring = ptr => new TextDecoder().decode(memory().subarray(ptr, memory().indexOf(0, ptr)));
  try {
    const env = Object.fromEntries(Object.entries(graphics.imports).map(([name, method]) =>
      [name, method.wasm ?? ((...args) => method({memory}, ...args))]));
    api = (await WebAssembly.instantiate(wasm, {env, tower:{trap(p, off) { throw Error(cstring(p)+' at '+off); }}})).instance.exports;
    api.tower_main();
    if (format !== 1) api.mixed_target(format);
    async function request(code) {
      for (const [isVertex, bytes] of [[1,vertex],[0,code]]) memory().set(bytes, api.mixed_reserve(isVertex, bytes.length));
      api.mixed_request();
      let status;
      while ((status = api.mixed_status()) === 0) await new Promise(resolve => setTimeout(resolve, 0));
      return status;
    }
    if (await request(fragment) !== 1) throw Error(cstring(api.mixed_message()));
    api.mixed_draw(false, negative);
    if (!negative) {
      const incompatible = new TextEncoder().encode('@fragment fn main() -> @location(0) vec4u { return vec4u(1); }');
      if (await request(incompatible) !== 2) throw Error('Integer-output replacement accepted');
      trace.rejection = cstring(api.mixed_message());
      api.mixed_draw(true, false);
    }
    api.mixed_close();
    trace.raw = await Promise.all(reads);
    success = true;
  } finally {
    release();
    await Promise.allSettled(reads);
    try {
      const frame = await graphics.finish(success);
      if (frame) { present(await canvasImage); present(frame.bitmap); }
    } catch (error) {
      if (!success || !negative) throw error;
      trace.validation = error.message;
    }
    if (negative && canvasImage) (await canvasImage).close();
  }
  return trace;
}

function checkTrace(trace, target, negative) {
  const events = name => trace.events.filter(e => e.name === name);
  const {device, queue} = trace;
  const [pipeline] = events('pipeline');
  const count = negative ? 1 : 2;
  const base = target.replace('-srgb','');
  assert.equal(events('pipeline').length, 1);
  assert.equal(pipeline.owner, device);
  assert.equal(pipeline.format, target);
  assert.equal(events('rejected').length, negative ? 0 : 1);
  if (!negative) {
    assert.equal(events('rejected')[0].format, target);
    assert.match(trace.rejection, /Uint/);
  } else {
    assert.match(trace.validation, /Number of entries \(2\)/);
    assert.match(trace.validation, /binding: 806/);
  }
  for (const name of ['buffer','texture','group','sampler','rejected'])
    assert.ok(events(name).every(e => e.owner === device), name);
  for (const name of ['submit','upload','completed','notified'])
    assert.ok(events(name).every(e => e.owner === queue), name);
  for (const name of ['pass','group','layout','draw','bindGroup','bindPipeline','surface','canvas','present','upload','sampler','map'])
    assert.equal(events(name).length, count, name);
  assert.equal(events('submit').length, count * 2);
  assert.equal(events('notified').length, count + 1);
  const volumes = events('texture').filter(e => e.descriptor.dimension === '3d');
  const targets = events('texture').filter(e => e.descriptor.dimension !== '3d');
  const uniforms = events('buffer').filter(e => e.descriptor.usage & 64); // GPUBufferUsage.UNIFORM
  assert.deepEqual([volumes.length, targets.length, uniforms.length], [count,count,count]);
  for (let i = 0; i < count; ++i) {
    const at = name => events(name)[i];
    const volume = volumes[i], dst = targets[i], buffer = uniforms[i], group = at('group'), pass = at('pass');
    for (const [t,f] of [[volume,'rgba8unorm'], [dst,target]]) {
      assert.equal(t.descriptor.format, f);
      assert.equal(t.format, f);
    }
    const size = {width:2,height:2,depthOrArrayLayers:2};
    assert.deepEqual(volume.descriptor.size, size);
    assert.deepEqual(dst.descriptor.size, {width:4,height:2});
    const view = texture => events('view').find(e => e.owner === texture.result && e.format === texture.format).result;
    assert.equal(at('upload').texture, volume.result);
    assert.deepEqual(at('upload').extent, size);
    assert.deepEqual(at('upload').layout, {bytesPerRow:8,rowsPerImage:2});
    const sampler = at('sampler');
    assert.equal(sampler.descriptor.addressModeU, 'repeat');
    for (const filter of ['magFilter','minFilter','mipmapFilter']) assert.equal(sampler.descriptor[filter] ?? 'nearest','nearest');
    const entries = [{binding:30,resource:buffer.result,offset:0,size:16}, {binding:298,resource:view(volume)}];
    if (!negative) entries.push({binding:806,resource:sampler.result});
    assert.deepEqual(group.entries, entries);
    assert.deepEqual([at('layout').owner, at('layout').index, at('layout').result], [pipeline.result,0,group.layout]);
    assert.deepEqual([at('bindPipeline').owner, at('bindPipeline').pipeline], [pass.result,pipeline.result]);
    assert.deepEqual([at('bindGroup').owner, at('bindGroup').index, at('bindGroup').group], [pass.result,0,group.result]);
    assert.deepEqual([at('draw').owner, at('draw').args, pass.view], [pass.result,[3,1,0,0],view(dst)]);
    assert.deepEqual([at('canvas').device, at('canvas').format, at('canvas').alpha], [device,base,'opaque']);
    assert.deepEqual([at('surface').owner, at('surface').format], [at('canvas').owner,base]);
    assert.deepEqual([at('present').owner, at('present').src, at('present').dst], [pass.owner,dst.result,at('surface').result]);
    const submit = events('submit')[2*i];
    assert.deepEqual(submit.commands, [events('finish').find(e => e.owner === pass.owner).result]);
    assert.ok(events('map').some(e => e.texture === dst.result && e.pitch === 256));
    const notify = events('notified').find(e => e.frame === i+1);
    assert.ok(trace.events.indexOf(notify) > trace.events.indexOf(submit));
    if (!negative && i === 0)
      assert.ok(trace.events.indexOf(notify) > trace.events.indexOf(events('submit')[2]));
    for (const resource of [volume,buffer]) {
      const retire = events('destroy').filter(e => e.owner === resource.result);
      assert.equal(retire.length, 1);
      assert.ok(trace.events.indexOf(retire[0]) > trace.events.indexOf(notify));
    }
  }
}

const build = resolve(process.argv[2]), repository = fileURLToPath(new URL('../../../', import.meta.url));
const oracle = (await WebAssembly.instantiate(await readFile(join(build, 'mixed_color_reference.wasm')), {
  env:{pow:Math.pow}, tower:{trap() { throw Error('Tower reference trapped'); }},
})).instance.exports;
oracle.tower_main();

async function checkMixedGroup(page, format, target, negative) {
  // JSON drops the undefined members of WebIDL dictionaries.
  const trace = JSON.parse(JSON.stringify(await page.evaluate(observe, {format, negative})));
  checkTrace(trace, target, negative);
  function compare(pictures, visible) {
    assert.equal(pictures.length, negative ? 1 : 2);
    for (const [frame, observed] of pictures.entries()) {
      assert.equal(observed.length, oracle.mixed_packet_size());
      new Uint8Array(oracle.memory.buffer, oracle.mixed_observed(), observed.length).set(observed);
      const mask = oracle.mixed_differences(frame, format, visible, negative);
      const reference = new Uint8Array(oracle.memory.buffer, oracle.mixed_reference(frame, format, visible), observed.length);
      assert.equal(mask, 0, `frame ${frame}${visible ? ' on the page' : ''} is ${[...observed]}, expected ${negative ? 'zeros' : [...reference]}`);
    }
  }
  compare(trace.raw, false);
  if (negative) return;
  const shots = [];
  for (const canvas of await page.locator('canvas').all()) {
    const {width, height, data} = await readPicture(await canvas.screenshot());
    assert.deepEqual([width, height], [4, 2]);
    shots.push(data);
  }
  compare(shots, true);
}

const {chromium} = await browsers(), selected = await chooseAdapter({chromium});
console.log(usesLine(selected));
const {channel, launchOptions} = browserOptions(selected.adapter);
const browser = await chromium.launch({channel, ...launchOptions});
let passed = 0, failures = 0;
async function check(title, run) {
  const page = await browser.newPage({deviceScaleFactor:1});
  page.setDefaultTimeout(0);   // a slow computer is no fault
  try {
    await page.route('**/*', route => {
      const path = decodeURIComponent(new URL(route.request().url()).pathname);
      if (path === '/') return route.fulfill({contentType:'text/html', body:'<!doctype html><meta charset="utf-8"><body></body>'});
      return route.fulfill({path:path.startsWith('/build/') ? join(build, path.slice(7)) : join(repository, path)});
    });
    await page.goto('http://127.0.0.1/');   // WebGPU needs a secure context
    const software = await page.evaluate(async () => (await navigator.gpu.requestAdapter()).info.isFallbackAdapter);
    assert.equal(software, selected.software, 'Expected ' + selected.name);
    const remark = await run(page);
    ++passed;
    console.log('PASS ' + title + (remark ? '\n  ' + remark + ' (' + selected.name + ')' : ''));
  } catch (error) {
    ++failures;
    console.log('FAILED ' + title + '\n' + error.stack);
  } finally {
    await page.close();
  }
}
const observer = (title, file, name, ...inputs) => check(title, page => page.evaluate(async ([file, name, inputs]) => {
  const remark = await (await import('/scaffolding/tests/webgpu/' + file))[name](...inputs);
  return typeof remark === 'string' ? remark : '';
}, [file, name, inputs]));
try {
  await observer('texture copy', 'check_texture_copy.mjs', 'checkTextureCopy', '/build/texture_copy.wasm');
  await observer('storage read', 'check_storage_read.mjs', 'checkStorageRead', '/build/storage_read.wasm');
  await observer('storage read of a wrong view', 'check_storage_read.mjs', 'checkStorageRead', '/build/storage_read.wasm', true);
  await observer('resident groups', 'check_resident_groups.mjs', 'checkResidentGroups', '/build/resident_groups.wasm');
  await observer('linked pair', 'check_flat_pair.mjs', 'checkFlatPair', '/build');
  await observer('indexed draws in a recording', 'check_caller_indexed.mjs', 'checkCallerIndexed', '/build/caller_indexed.wasm', '/build/vertex.wgsl');
  await observer('counted draws in a pass', 'check_post_commands.mjs', 'checkPostCommands', '/build/post_commands.wasm');
  for (const [i, target] of ['rgba8unorm', 'rgba8unorm-srgb', 'bgra8unorm-srgb'].entries()) {
    await check('mixed group, ' + target, page => checkMixedGroup(page, i + 1, target, false));
    await check('mixed group without its sampler, ' + target, page => checkMixedGroup(page, i + 1, target, true));
  }
} finally { await browser.close(); }
console.log(`${passed} checks of the browser provider passed`);
if (failures) {
  console.log(failures + ' failed');
  process.exitCode = 1;
}
