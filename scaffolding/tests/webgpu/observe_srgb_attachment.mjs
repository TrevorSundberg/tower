// WebIDL and screenshot boundary for the pinned mixed guest. One browser page,
// one provider-owned GPUDevice, one completed draw and readback at a time.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {mkdir, readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {chromium} from '../../../playground/node_modules/playwright/index.mjs';
import png from '../../../playground/node_modules/pngjs/lib/png.js';

async function openProbe() {
  const {openGraphics} = await import('./graphics-imports.mjs');
  const formats = ['rgba8unorm', 'rgba8unorm-srgb', 'bgra8unorm-srgb'];
  const size = {width:4, height:2};
  let device, adapter, frame, staging, bitmap, floatTarget;
  const views = new WeakMap();
  function hook(type, name, observe) {
    const original = type.prototype[name];
    type.prototype[name] = function(...args) {
      return observe(this, args, () => original.apply(this, args));
    };
  }
  hook(GPUAdapter, 'requestDevice', async (owner, _, call) => {
    if (device) throw Error('A second device was requested');
    adapter = owner;
    device = await call();
    return device;
  });
  hook(GPUDevice, 'createTexture', (_, [d], call) => {
    if (d.usage & GPUTextureUsage.RENDER_ATTACHMENT && floatTarget) d.format = 'rgba32float';
    frame.textures.push(structuredClone(d));
    return call();
  });
  hook(GPUTexture, 'createView', (texture, [d], call) => {
    const view = call();
    views.set(view, {format:d?.format ?? texture.format, descriptor:d ?? {}});
    return view;
  });
  hook(GPUDevice, 'createRenderPipelineAsync', (_, [d], call) => {
    if (floatTarget) d.fragment.targets[0].format = 'rgba32float';
    frame.pipeline = {targets:d.fragment.targets, primitive:d.primitive, layout:d.layout,
      vertex:d.vertex.entryPoint, fragment:d.fragment.entryPoint};
    return call();
  });
  hook(GPUDevice, 'createShaderModule', (_, [d], call) => {
    frame.modules.push(d.code);
    return call();
  });
  hook(GPUQueue, 'writeTexture', (_, [,data,layout,extent], call) => {
    frame.upload = {bytes:[...data], layout, extent};
    return call();
  });
  hook(GPUDevice, 'createSampler', (_, [d], call) => { frame.sampler = d; return call(); });
  hook(GPURenderPassEncoder, 'setBindGroup', (_, [index], call) => { frame.bound.push(index); return call(); });
  hook(GPUDevice, 'createBindGroup', (_, [d], call) => {
    frame.entries = d.entries.map(({binding,resource}) => ({binding, offset:resource.offset,size:resource.size}));
    return call();
  });
  hook(GPUCommandEncoder, 'beginRenderPass', (_, [d], call) => {
    frame.attachment = {...d.colorAttachments[0], view:views.get(d.colorAttachments[0].view)};
    return call();
  });
  hook(GPUCanvasContext, 'configure', (_, [d], call) => {
    frame.canvas = {format:d.format, alphaMode:d.alphaMode, usage:d.usage, viewFormats:d.viewFormats ?? []};
    return call();
  });
  hook(GPUQueue, 'submit', (_, __, call) => { ++frame.submits; return call(); });
  function copyForMap(encoder, source) {
    staging = device.createBuffer({size:256 * size.height, usage:GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ});
    encoder.copyTextureToBuffer(source, {buffer:staging, bytesPerRow:256}, size);
  }
  hook(GPUCommandEncoder, 'copyTextureToTexture', (encoder, [src,dst], call) => {
    copyForMap(encoder, src);
    // A float target cannot be copied to the provider's 8-bit swap texture.
    if (src.texture.format === 'rgba32float') return;
    frame.copy = [src.texture.format, dst.texture.format];
    return call();
  });
  hook(OffscreenCanvas, 'transferToImageBitmap', (_, __, call) => {
    const result = call();
    if (frame.copy) bitmap = createImageBitmap(result);
    return result;
  });

  const graphics = await openGraphics([]);
  async function load(path) {
    const response = await fetch(path);
    if (!response.ok) throw Error(path + ' HTTP ' + response.status);
    return new Uint8Array(await response.arrayBuffer());
  }
  async function provider(name, format, edit, vertex, fragment) {
    let api;
    const memory = () => new Uint8Array(api.memory.buffer);
    const message = ptr => new TextDecoder().decode(memory().subarray(ptr, memory().indexOf(0, ptr)));
    const env = Object.fromEntries(Object.entries(graphics.imports).map(([key,fn]) =>
      [key, fn.wasm ?? ((...args) => fn({memory}, ...args))]));
    const wasm = await load(name === 'sample' ? 'mixed.wasm' : 'unbound.wasm');
    api = (await WebAssembly.instantiate(wasm, {env,tower:{trap(ptr,off) { throw Error(message(ptr)+' at '+off); }}})).instance.exports;
    api.tower_main();
    api.mixed_target(floatTarget ? 1 : formats.indexOf(format)+1);
    for (const [v,bytes] of [[1,vertex],[0,fragment]]) memory().set(bytes, api.mixed_reserve(v,bytes.length));
    api.mixed_request();
    const deadline = performance.now() + 15000;
    let status;
    while ((status = api.mixed_status()) === 0) {
      if (performance.now() > deadline) throw Error('Pipeline request timed out');
      await new Promise(resolve => setTimeout(resolve,0));
    }
    if (status !== 1) throw Error(message(api.mixed_message()));
    if (name === 'sample') api.mixed_draw(edit, false);
    else api.draw_unbound();
    api.mixed_close();
  }
  async function direct(format, vertex, fragment) {
    const stage = bytes => ({module:device.createShaderModule({code:new TextDecoder().decode(bytes)}), entryPoint:'main'});
    const pipeline = await device.createRenderPipelineAsync({layout:'auto', vertex:{...stage(vertex),buffers:[]},
      fragment:{...stage(fragment),targets:[{format}]}, primitive:{topology:'triangle-list'}});
    const target = device.createTexture({size,format,usage:GPUTextureUsage.COPY_SRC | GPUTextureUsage.RENDER_ATTACHMENT});
    const encoder = device.createCommandEncoder();
    const pass = encoder.beginRenderPass({colorAttachments:[{view:target.createView(), loadOp:'clear',storeOp:'store',clearValue:[1,0,1,1]}]});
    pass.setPipeline(pipeline);
    pass.draw(3,1,0,0);
    pass.end();
    let canvas;
    if (format === 'rgba32float') copyForMap(encoder,{texture:target});
    else {
      canvas = new OffscreenCanvas(size.width,size.height);
      const context = canvas.getContext('webgpu');
      context.configure({device,format:format.replace('-srgb',''),alphaMode:'opaque',
        usage:GPUTextureUsage.COPY_DST | GPUTextureUsage.RENDER_ATTACHMENT});
      encoder.copyTextureToTexture({texture:target},{texture:context.getCurrentTexture()},size);
    }
    device.queue.submit([encoder.finish()]);
    canvas?.transferToImageBitmap().close();
    await device.queue.onSubmittedWorkDone();
    target.destroy();
  }
  window.drawProbe = async ({path,name,format,edit}) => {
    frame = {textures:[], modules:[], bound:[], submits:0};
    staging = bitmap = null;
    floatTarget = path === 'provider' && format === 'rgba32float';
    const [vertex,fragment] = await Promise.all(['triangle.wgsl',name === 'sample' ? 'mixed_group_fragment.wgsl' : name+'.wgsl'].map(load));
    device.pushErrorScope('validation');
    try {
      if (path === 'provider') await provider(name,format,edit,vertex,fragment);
      else await direct(format,vertex,fragment);
      await device.queue.onSubmittedWorkDone();
      frame.completed = true;
      await staging.mapAsync(GPUMapMode.READ);
      const mapped = new Uint8Array(staging.getMappedRange());
      frame.raw = [];
      const stride = format === 'rgba32float' ? 16 : 4;
      for (let y = 0; y < size.height; ++y) frame.raw.push(...mapped.subarray(y*256,y*256 + size.width*stride));
      staging.unmap();
      if (bitmap) {
        const canvas = document.createElement('canvas');
        Object.assign(canvas,size);
        document.body.replaceChildren(canvas);
        canvas.getContext('bitmaprenderer').transferFromImageBitmap(await bitmap);
      }
    } finally {
      staging?.destroy();
      const error = await device.popErrorScope();
      if (error) throw Error(error.message);
    }
    return frame;
  };
  window.closeProbe = async () => (await graphics.finish(true))?.bitmap?.close();
  const limits = object => Object.fromEntries(Object.keys(Object.getPrototypeOf(object)).map(k => [k,object[k]]));
  return {info:Object.fromEntries(['vendor','device','description','type','backend','driver','isFallbackAdapter'].map(k => [k,adapter.info[k]])),
    adapterLimits:limits(adapter.limits), deviceLimits:limits(device.limits), features:[...adapter.features], enabled:[...device.features]};
}

const [url, out, sealed, site, cpuPath, mode='compare'] = process.argv.slice(2);
assert.ok(mode === 'capture' || mode === 'compare');
const digest = value => createHash('sha256').update(value).digest('hex');
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--enable-features=Vulkan',
  '--disable-vulkan-surface','--use-angle=vulkan','--ignore-gpu-blocklist',
]});
try {
  await mkdir(out,{recursive:true});
  const save = (name, data) => writeFile(join(out,name),data);
  const cdp = await browser.newBrowserCDPSession();
  const page = await browser.newPage({deviceScaleFactor:1});
  await page.goto(url);
  const adapter = await page.evaluate(openProbe);
  await save('adapter.json',JSON.stringify({...adapter,browser:browser.version(),devices:(await cdp.send('SystemInfo.getInfo')).gpu.devices},null,2));
  assert.equal(adapter.info.description,'NVIDIA GeForce RTX 4070 Ti');
  assert.match(adapter.info.driver,/595\.99\.02/);
  assert.equal(adapter.info.isFallbackAdapter,false);
  async function oracle(path) {
    const {instance} = await WebAssembly.instantiate(await readFile(path),{
      env:{pow:Math.pow}, tower:{trap() { throw Error('CPU oracle trapped'); }},
    });
    instance.exports.tower_main();
    return instance.exports;
  }
  const cpu = await oracle(cpuPath);
  const original = await oracle(join(sealed,'serve/reference.wasm'));
  const frames = new Map();
  const report = {cpuSum:cpu.summed_blue(), cpuPacket:cpu.packet_blue(), originalDifferences:[], measured:[]};
  async function draw(name, format, path, edit=false) {
    const label = [name,edit?'edited':'stock',format,path].join('-');
    const t = await page.evaluate(args => window.drawProbe(args),{name,format,path,edit});
    t.modules = t.modules.map(digest);
    const raw = Buffer.from(t.raw);
    await save(label+'.bin',raw);
    if (format === 'rgba32float') t.words = Array.from({length:raw.length/4},(_,i) => raw.readUInt32LE(4*i).toString(16).padStart(8,'0'));
    else {
      const shot = png.PNG.sync.read(await page.locator('canvas').screenshot({path:join(out,label+'.png')}));
      assert.deepEqual([shot.width,shot.height],[4,2]);
      t.visible = [...shot.data];
    }
    await save(label+'.json', JSON.stringify(t,null,2));
    const shaders = ['triangle.wgsl',name === 'sample' ? 'mixed_group_fragment.wgsl' : name+'.wgsl'];
    assert.deepEqual(t.modules,await Promise.all(shaders.map(async file => digest(await readFile(join(site,file))))));
    assert.deepEqual(t.pipeline.targets,[{format}]);
    assert.deepEqual(t.attachment.view,{format,descriptor:{}});
    assert.equal(t.submits,1);
    assert.ok(t.completed);
    assert.deepEqual(t.bound,name === 'sample' ? [0] : []);
    if (name === 'sample') {
      const ref = JSON.parse(await readFile(join(sealed,'proof/final/rgba8unorm-srgb.json')));
      const upload = ref.events.find(e => e.name === 'upload');
      assert.deepEqual(t.upload,{bytes:upload.bytes,layout:upload.layout,extent:upload.extent});
      assert.deepEqual(t.entries.map(e => e.binding),[30,298,806]);
      assert.deepEqual(t.textures.find(d => d.dimension==='3d'),ref.events.find(e => e.descriptor?.dimension==='3d').descriptor);
    }
    if (t.visible) {
      assert.deepEqual(t.copy,[format,format.replace('-srgb','')]);
      assert.equal(t.canvas.alphaMode,'opaque');
      const logical = [...raw];
      if (format.startsWith('bgra')) for (let i=0;i<logical.length;i+=4) [logical[i],logical[i+2]] = [logical[i+2],logical[i]];
      assert.deepEqual(t.visible,logical);
      if (name === 'sample') {
        const ref = JSON.parse(await readFile(join(sealed,'proof/final',format+'.json')));
        assert.deepEqual(t.raw,ref.raw[+edit]);
        assert.deepEqual(t.visible,ref.visible[+edit]);
        const formatId = ['rgba8unorm','rgba8unorm-srgb','bgra8unorm-srgb'].indexOf(format) + 1;
        for (const [source,visible] of [['raw',false],['visible',true]]) {
          const observed = t[source];
          const ptr = original.mixed_reference(edit,formatId,visible);
          const expected = [...new Uint8Array(original.memory.buffer,ptr,original.mixed_packet_size())];
          new Uint8Array(original.memory.buffer,original.mixed_observed(),observed.length).set(observed);
          const mask = original.mixed_differences(edit,formatId,visible,false) >>> 0;
          const offset = !visible && formatId === 3 ? 20 : 22;
          assert.equal(mask,formatId === 1 ? 0 : 1 << offset);
          if (mask) report.originalDifferences.push({label,source,offset,expected:expected[offset],observed:observed[offset]});
        }
      }
    }
    frames.set(label,t);
    return t;
  }
  for (const edit of [false,true]) await draw('sample','rgba32float','provider',edit);
  const pixel = (frame, i) => frame.words.slice(4*i,4*i+4);
  const stockPixel = pixel(frames.get('sample-stock-rgba32float-provider'),5);
  for (const edition of ['stock','edited']) {
    const words = pixel(frames.get('sample-'+edition+'-rgba32float-provider'),5);
    assert.deepEqual([parseInt(words[2],16),report.cpuSum],[report.cpuPacket,report.cpuPacket]);
  }
  if (mode === 'compare') {
    for (const format of ['rgba8unorm','rgba8unorm-srgb','bgra8unorm-srgb']) {
      for (const edit of [false,true]) await draw('sample',format,'provider',edit);
    }
    for (const name of ['constant','boundary']) for (const format of ['rgba32float','rgba8unorm','rgba8unorm-srgb','bgra8unorm-srgb']) {
      const p = await draw(name,format,'provider');
      const d = await draw(name,format,'direct');
      for (const field of ['raw','visible','textures','attachment','pipeline','modules','copy']) assert.deepEqual(p[field],d[field],field);
      if (format !== 'rgba32float') assert.deepEqual(p.canvas,d.canvas);
    }
  }
  if (mode === 'compare') {
    for (const name of ['constant','boundary']) {
      const float = frames.get(name+'-stock-rgba32float-provider');
      const linear = frames.get(name+'-stock-rgba8unorm-provider').visible;
      const srgb = frames.get(name+'-stock-rgba8unorm-srgb-provider').visible;
      assert.deepEqual(srgb,frames.get(name+'-stock-bgra8unorm-srgb-provider').visible);
      for (let i=0; i<float.words.length/4; ++i) {
        const words = pixel(float,i);
        if (name === 'constant') {
          assert.deepEqual(words,stockPixel);
          assert.deepEqual(srgb.slice(4*i,4*i+4),frames.get('sample-stock-rgba8unorm-srgb-provider').visible.slice(20,24));
        } else if (i >= 4) {
          assert.deepEqual(words,pixel(float,i-4));
          assert.deepEqual(srgb.slice(i*4,i*4+4),srgb.slice((i-4)*4,(i-3)*4));
        }
        const ideal = words.map((w,c) => cpu.ideal_byte(parseInt(w,16),c !== 3));
        assert.deepEqual(linear.slice(4*i,4*i+4),words.map(w => cpu.ideal_byte(parseInt(w,16),false)));
        report.measured.push({name,x:i%4,y:Math.floor(i/4),words,ideal,storedRGBA:srgb.slice(4*i,4*i+4)});
      }
    }
    assert.equal(report.originalDifferences.length,8);
    await save('comparison.json',JSON.stringify(report,null,2));
  }
  await page.evaluate(() => window.closeProbe());
} finally { await browser.close(); }
