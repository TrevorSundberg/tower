// Standalone hardware observation. See scaffolding/tests/webgpu/README.md.
import assert from 'node:assert/strict';
import {mkdir, readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {chromium} from '../../../playground/node_modules/playwright/index.mjs';
import png from '../../../playground/node_modules/pngjs/lib/png.js';

async function observe({format, negative, bridge, guest}) {
  const {openGraphics} = await import('./' + bridge);
  async function load(name) {
    const response = await fetch(name);
    if (!response.ok) throw Error(name + ' HTTP ' + response.status);
    return new Uint8Array(await response.arrayBuffer());
  }
  const [wasm, vertex, fragment] = await Promise.all([guest, 'triangle.wgsl', 'mixed_group_fragment.wgsl'].map(load));
  const trace = globalThis.trace = {events:[], raw:[]};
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
    trace.adapter = Object.fromEntries(['vendor','architecture','device','description','type','backend','driver','isFallbackAdapter']
      .map(key => [key, adapter.info[key]]));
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
      const deadline = performance.now() + 10000;
      let status;
      while ((status = api.mixed_status()) === 0) {
        if (performance.now() > deadline) throw Error('Pipeline timed out');
        await new Promise(resolve => setTimeout(resolve, 0));
      }
      return status;
    }
    const start = performance.now();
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
    trace.guestBytes = memory().length;
    trace.requestToMapMs = performance.now() - start;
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
  assert.equal(trace.adapter.isFallbackAdapter, false);
  assert.ok(['discrete GPU','integrated GPU'].includes(trace.adapter.type), trace.adapter.type);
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

const [url, reference, output, mode = 'qualify'] = process.argv.slice(2);
await mkdir(output, {recursive:true});
const oracle = (await WebAssembly.instantiate(await readFile(reference), {
  env:{pow:Math.pow}, tower:{trap() { throw Error('Tower reference trapped'); }},
})).instance.exports;
oracle.tower_main();
const formats = ['rgba8unorm','rgba8unorm-srgb','bgra8unorm-srgb'];
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--enable-features=Vulkan',
  '--disable-vulkan-surface','--use-angle=vulkan','--ignore-gpu-blocklist',
]});
const failures = [];
async function run(format, negative, bridge, guest, label) {
  const target = formats[format-1];
  const page = await browser.newPage({deviceScaleFactor:1});
  const file = suffix => join(output, label + suffix);
  let trace = {};
  try {
    await page.goto(url);
    const cdp = await page.context().newCDPSession(page);
    await cdp.send('Performance.enable');
    const taskSeconds = async () => (await cdp.send('Performance.getMetrics')).metrics.find(m => m.name === 'TaskDuration').value;
    const before = await taskSeconds();
    trace = await page.evaluate(observe, {format,negative,bridge,guest});
    trace.taskMs = 1000 * (await taskSeconds() - before);
    trace.visible = [];
    for (const canvas of await page.locator('canvas').all()) {
      const shot = png.PNG.sync.read(await canvas.screenshot({path:file('-'+trace.visible.length+'.png')}));
      assert.deepEqual([shot.width,shot.height], [4,2]);
      trace.visible.push([...shot.data]);
    }
    function expected(edited, visible) {
      const ptr = oracle.mixed_reference(edited,format,visible);
      return [...new Uint8Array(oracle.memory.buffer, ptr, oracle.mixed_packet_size())];
    }
    trace.expectedRaw = [expected(false,false), expected(true,false)];
    trace.expectedVisible = [expected(false,true), expected(true,true)];
    for (const [i,raw] of trace.raw.entries()) await writeFile(file('-'+i+'.bin'), Buffer.from(raw));
    // JSON serialization drops undefined WebIDL dictionary members.
    checkTrace(JSON.parse(JSON.stringify(trace)), target, negative);
    trace.differences = [];
    for (const source of negative ? ['raw'] : ['raw','visible']) {
      assert.equal(trace[source].length, negative ? 1 : 2, source);
      for (const [frame, observed] of trace[source].entries()) {
        assert.equal(observed.length, oracle.mixed_packet_size(), source);
        new Uint8Array(oracle.memory.buffer, oracle.mixed_observed(), observed.length).set(observed);
        const visible = source === 'visible';
        const mask = oracle.mixed_differences(frame, format, visible, negative);
        if (negative) assert.notEqual(oracle.mixed_differences(frame, format, visible, false), 0);
        const reference = visible ? trace.expectedVisible : trace.expectedRaw;
        for (const offset of observed.keys()) if (mask & (1 << offset))
          trace.differences.push({source, frame, offset, expected:negative ? 0 : reference[frame][offset], observed:observed[offset]});
      }
    }
    assert.deepEqual(trace.differences, []);
    console.log(label, trace.adapter.description, 'passed');
  } catch (error) {
    trace = Object.assign(await page.evaluate(() => globalThis.trace ?? {}).catch(() => ({})), trace);
    trace.error = String(error.stack);
    failures.push(label);
    console.error(label, trace.error);
  } finally {
    await writeFile(file('.json'), JSON.stringify(trace,null,2)+'\n');
    await page.close();
  }
}
try {
  const session = await browser.newBrowserCDPSession();
  const {gpu} = await session.send('SystemInfo.getInfo');
  await writeFile(join(output,'browser.json'), JSON.stringify({version:browser.version(),devices:gpu.devices},null,2)+'\n');
  if (mode === 'qualify') {
    for (const [i,target] of formats.entries()) for (const negative of [false,true])
      await run(i+1,negative,'graphics-imports.mjs','mixed.wasm',target+(negative?'-missing':''));
  } else if (mode === 'measure') {
    for (let i = 0; i <= 6; ++i) {
      for (const parent of (i%2 ? [false,true] : [true,false])) {
        console.log('Start sample', i, parent?'parent':'candidate');
        await run(1,false,parent?'pr23.mjs':'graphics-imports.mjs',parent?'pr23.wasm':'mixed.wasm',i+'-'+(parent?'parent':'candidate'));
        if (failures.length) throw Error('Linear pixel or ownership check failed during comparison');
      }
    }
  } else throw Error('Expected qualify or measure');
} finally { await browser.close(); }
if (failures.length) throw Error('Hardware checks failed: '+failures.join(', '));
