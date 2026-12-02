// Device observation for the Tower resident color fixture. Serve color.wasm,
// graphics-imports.mjs and host-bytes.mjs from the supplied loopback directory.
import assert from 'node:assert/strict';
import {mkdir, readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {chromium} from '../../../playground/node_modules/playwright/index.mjs';
import png from '../../../playground/node_modules/pngjs/lib/png.js';

async function draw(which) {
  const {openGraphics} = await import('./graphics-imports.mjs');
  const program = await WebAssembly.compileStreaming(fetch('./color.wasm'));
  const trace = {views:[], attachments:[], targets:[], entries:[], bound:[], draws:[], copies:[], canvas:[], submitted:0, completed:0};
  const reads = [], pipelines = [], views = new WeakMap();
  const guestStages = [], guestRanges = [], deviceStages = [];
  let firstPresentation;
  let device;
  function after(type, method, inspect) {
    const original = type.prototype[method];
    type.prototype[method] = function(...args) {
      return inspect(this, args, original.apply(this, args));
    };
  }
  after(GPUAdapter, 'requestDevice', async (adapter, args, promise) => {
    trace.adapter = Object.fromEntries(['vendor','architecture','device','description','backend','driver','type','isFallbackAdapter']
      .map(key => [key, adapter.info[key]]));
    device = await promise;
    trace.features = [...device.features];
    return device;
  });
  after(GPUDevice, 'createShaderModule', (_, [desc], module) => {
    deviceStages.push(desc.code);
    return module;
  });
  after(OffscreenCanvas, 'transferToImageBitmap', (_, args, bitmap) => {
    firstPresentation ??= createImageBitmap(bitmap);
    return bitmap;
  });
  after(GPUTexture, 'createView', (texture, [desc], view) => {
    const format = desc?.format ?? texture.format;
    trace.views.push(format);
    views.set(view, format);
    return view;
  });
  after(GPUCommandEncoder, 'beginRenderPass', (_, [desc], pass) => {
    trace.attachments.push(views.get(desc.colorAttachments[0].view));
    return pass;
  });
  after(GPUDevice, 'createRenderPipelineAsync', async (_, [desc], promise) => {
    trace.targets.push(desc.fragment.targets[0].format);
    trace.entries.push([desc.vertex.entryPoint, desc.fragment.entryPoint]);
    const pipeline = await promise;
    pipelines.push(pipeline);
    return pipeline;
  });
  after(GPURenderPassEncoder, 'setPipeline', (_, [p]) => { trace.bound.push(pipelines.indexOf(p)); });
  after(GPURenderPassEncoder, 'draw', (_, args) => { trace.draws.push(args); });
  after(GPUCanvasContext, 'configure', (ctx) => {
    const {format, alphaMode, viewFormats} = ctx.getConfiguration();
    trace.canvas.push({format, alphaMode, viewFormats});
  });
  after(GPUCommandEncoder, 'copyTextureToTexture', (encoder, [src, dst, size]) => {
    trace.copies.push([src.texture.format, dst.texture.format]);
    // Observe the stored attachment before the opaque canvas consumes alpha.
    const pitch = 256;
    const buffer = device.createBuffer({size:pitch*size.height, usage:GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ});
    encoder.copyTextureToBuffer(src, {buffer, bytesPerRow:pitch}, size);
    reads.push({buffer, pitch, size});
  });
  after(GPUQueue, 'submit', () => { ++trace.submitted; });
  after(GPUQueue, 'onSubmittedWorkDone', async (_, args, promise) => { await promise; ++trace.completed; });
  trace.preferred = navigator.gpu.getPreferredCanvasFormat();
  const graphics = await openGraphics([]);
  let api, success = false;
  const memory = () => new Uint8Array(api.memory.buffer);
  const cstring = ptr => new TextDecoder().decode(memory().subarray(ptr, memory().indexOf(0, ptr)));
  try {
    const env = Object.fromEntries(Object.entries(graphics.imports).map(([name, method]) =>
      [name, method.wasm ?? ((...args) => method({memory}, ...args))]));
    const submitModule = env.webgpu_device_shader_module;
    env.webgpu_device_shader_module = (id, ptr, size) => {
      guestRanges.push({ptr, size});
      guestStages.push([...memory().slice(ptr, ptr + size)]);
      return submitModule(id, ptr, size);
    };
    api = (await WebAssembly.instantiate(program, {env, tower:{trap(ptr, offset) { throw Error(cstring(ptr)+' at '+offset); }}})).exports;
    api.tower_main();
    const start = performance.now();
    api.color_begin(which);
    const deadline = performance.now() + 10000;
    while (!api.color_tick()) {
      if (performance.now() > deadline) throw Error('Resident pipeline timed out');
      await new Promise(resolve => setTimeout(resolve, 0));
    }
    trace.diagnostic = cstring(api.color_message());
    trace.readbacks = [];
    for (const {buffer, pitch, size} of reads) {
      await buffer.mapAsync(GPUMapMode.READ);
      const data = new Uint8Array(buffer.getMappedRange());
      const rows = [];
      for (let y = 0; y < size.height; ++y) rows.push(...data.subarray(y*pitch, y*pitch + size.width*4));
      trace.readbacks.push(rows);
      buffer.unmap();
    }
    Object.assign(trace, {guestRanges, guestStages, deviceStages, drawReadbackMs:performance.now() - start, memoryBytes:memory().length});
    success = true;
  } finally {
    try {
      const frame = await graphics.finish(success);
      if (frame) {
        const first = document.body.appendChild(document.createElement('canvas'));
        first.width = frame.bitmap.width;
        first.height = frame.bitmap.height;
        first.getContext('bitmaprenderer').transferFromImageBitmap(await firstPresentation);
        const canvas = document.body.appendChild(document.createElement('canvas'));
        canvas.width = frame.bitmap.width;
        canvas.height = frame.bitmap.height;
        canvas.getContext('bitmaprenderer').transferFromImageBitmap(frame.bitmap);
      }
    } finally { for (const {buffer} of reads) buffer.destroy(); }
  }
  return trace;
}

const [url, reference, output, vertexPath, fragmentPath] = process.argv.slice(2);
const vertex = await readFile(vertexPath);
const fragment = await readFile(fragmentPath);
await mkdir(output, {recursive:true});
const {instance} = await WebAssembly.instantiate(await readFile(reference), {
  env:{pow:Math.pow}, tower:{trap() { throw Error('Tower pixel reference trapped'); }},
});
instance.exports.tower_main();
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--enable-features=Vulkan',
  '--disable-vulkan-surface','--use-angle=vulkan','--ignore-gpu-blocklist',
]});
try {
  const cdp = await browser.newBrowserCDPSession();
  const {gpu} = await cdp.send('SystemInfo.getInfo');
  await writeFile(join(output, 'browser.json'), JSON.stringify({version:browser.version(), devices:gpu.devices}, null, 2)+'\n');
  const failures = [];
  const formats = ['rgba8unorm','rgba8unorm-srgb','bgra8unorm-srgb'];
  for (const [which, target] of formats.entries()) {
    const page = await browser.newPage({deviceScaleFactor:1});
    try {
      await page.goto(url);
      const trace = await page.evaluate(draw, which);
      const shot = png.PNG.sync.read(await page.locator('canvas').last().screenshot({path:join(output, target+'.png')}));
      const first = png.PNG.sync.read(await page.locator('canvas').first().screenshot({path:join(output, target+'-first.png')}));
      function expected(visible) {
        const bytes = Buffer.alloc(16);
        for (let i = 0; i < 4; ++i) bytes.writeUInt32LE(
          instance.exports.reference_pixel(i%2, which !== 0, which === 2 && !visible, visible) >>> 0, i*4);
        return [...bytes];
      }
      Object.assign(trace, {firstVisible:[...first.data], visible:[...shot.data], expectedVisible:expected(true), expectedRaw:expected(false)});
      await writeFile(join(output, target+'.json'), JSON.stringify(trace, null, 2)+'\n');
      assert.equal(trace.adapter.isFallbackAdapter, false);
      for (const [i, bytes] of [vertex, fragment, vertex].entries()) {
        assert.deepEqual(Buffer.from(trace.guestStages[i]), bytes);
      }
      assert.equal(trace.guestStages.length, 4);
      assert.equal(trace.deviceStages.length, 4);
      for (const [i, text] of trace.deviceStages.entries()) {
        assert.deepEqual(Buffer.from(text), Buffer.from(trace.guestStages[i]));
      }
      assert.match(trace.deviceStages[3], /@location\(0\) vec4u/);
      assert.deepEqual(trace.firstVisible, trace.expectedVisible);
      const base = target.replace('-srgb','');
      assert.deepEqual(trace.views, [target, target]);
      assert.deepEqual(trace.attachments, trace.views);
      assert.deepEqual(trace.targets, [target, target]);
      assert.deepEqual(trace.entries, [['main', 'main'], ['main', 'main']]);
      assert.deepEqual(trace.bound, [0, 0]);
      assert.deepEqual(trace.draws, [[3,1,0,0],[3,1,0,0]]);
      assert.deepEqual(trace.copies, [[target, base],[target, base]]);
      assert.ok(trace.canvas.every(c => c.format === base && c.alphaMode === 'opaque'));
      assert.equal(trace.canvas.length, 2);
      assert.equal(trace.submitted, 2);
      assert.ok(trace.completed >= 2);
      assert.match(trace.diagnostic, /uint|u32/i);
      assert.deepEqual(trace.readbacks, [trace.expectedRaw, trace.expectedRaw]);
      assert.deepEqual([shot.width, shot.height], [2,2]);
      assert.deepEqual(trace.visible, trace.expectedVisible);
      console.log(target, trace.adapter.description, 'two draws, rejection replay and canvas pixels passed');
    } catch (error) {
      await writeFile(join(output, target+'.error.txt'), String(error.stack)+'\n');
      failures.push(new Error(target, {cause:error}));
    } finally { await page.close(); }
  }
  if (failures.length) throw new AggregateError(failures, 'Resident color qualification failed');
} finally { await browser.close(); }
