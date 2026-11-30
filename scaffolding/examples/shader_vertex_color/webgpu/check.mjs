// Browser API observation and lossless desktop capture for webgpu_check.mjs.
import assert from 'node:assert/strict';
import png from '../../../../playground/node_modules/pngjs/lib/png.js';
import {readFile, writeFile, mkdir} from 'node:fs/promises';
import {execFileSync} from 'node:child_process';
import {join} from 'node:path';

function observe() {
  const state = window.vertexTrace = {events:[], pipelines:[], bound:[], uploads:{}, compilations:[], errors:[]};
  const sources = new WeakMap(), pipelines = new WeakMap(), handles = new WeakMap();
  let next = 0;
  function handle(value) {
    if (!handles.has(value)) handles.set(value, ++next);
    return handles.get(value);
  }
  function hook(proto, name, observeCall) {
    const original = proto[name];
    proto[name] = function(...args) {
      const result = original.apply(this, args);
      return observeCall(this, args, result);
    };
  }
  hook(GPUAdapter.prototype, 'requestDevice', async (adapter, args, promise) => {
    state.adapter = Object.fromEntries(['vendor','architecture','device','description','backend','driver',
      'type','isFallbackAdapter'].map(key => [key, adapter.info[key]]));
    const device = await promise;
    device.addEventListener('uncapturederror', e => state.errors.push(e.error.message));
    window.vertexDevice = device;
    return device;
  });
  const mappedUploads = new WeakMap();
  hook(GPUBuffer.prototype, 'getMappedRange', (buffer, _, bytes) => {
    if (buffer.usage & GPUBufferUsage.COPY_SRC) mappedUploads.set(buffer, bytes);
    return bytes;
  });
  const unmap = GPUBuffer.prototype.unmap;
  GPUBuffer.prototype.unmap = function() {
    const bytes = mappedUploads.get(this);
    if (bytes) {
      state.uploads[this.label] = Array.from(new Uint8Array(bytes));
      mappedUploads.delete(this);
    }
    return unmap.call(this);
  };
  hook(GPUDevice.prototype, 'createShaderModule', (_, [desc], module) => {
    sources.set(module, desc.code);
    return module;
  });
  hook(GPUShaderModule.prototype, 'getCompilationInfo', async (module, _, promise) => {
    const info = await promise;
    state.compilations.push({stage:module.label, messages:Array.from(info.messages,
      ({type,message,lineNum,linePos}) => ({type,message,lineNum,linePos}))});
    return info;
  });
  hook(GPUDevice.prototype, 'createRenderPipelineAsync', async (_, [desc], promise) => {
    const pipeline = await promise;
    window.vertexDescriptor = desc;
    const {vertex, fragment} = desc;
    const index = state.pipelines.push({vertex:sources.get(vertex.module), fragment:sources.get(fragment.module),
      entries:[vertex.entryPoint,fragment.entryPoint], buffers:vertex.buffers, target:fragment.targets[0].format}) - 1;
    pipelines.set(pipeline, index);
    return pipeline;
  });
  hook(GPURenderPassEncoder.prototype, 'setPipeline', (_, [pipeline]) => {
    state.bound.push(pipelines.get(pipeline));
    state.events.push(['setPipeline',handle(pipeline)]);
  });
  hook(GPURenderPassEncoder.prototype, 'setVertexBuffer', (_, [slot, buffer, offset = 0, size = buffer.size]) => {
    state.events.push(['vertex', slot, handle(buffer), buffer.label, offset, size]);
  });
  hook(GPURenderPassEncoder.prototype, 'draw', (_, args) => { state.events.push(['draw',...args]); });
  hook(GPUCommandEncoder.prototype, 'copyBufferToBuffer', (_, [src, srcOffset, dst, dstOffset, size]) => {
    state.events.push(['upload',src.label,srcOffset,dst.label,dstOffset,size]);
  });
  hook(GPUCommandEncoder.prototype, 'copyTextureToBuffer', (_, [src, dst, size]) => {
    state.events.push(['readback',handle(src.texture),handle(dst.buffer),dst.offset,dst.bytesPerRow,size]);
  });
  hook(GPUCommandEncoder.prototype, 'copyTextureToTexture', (_, [src, dst]) => {
    state.events.push(['copy image',handle(src.texture),handle(dst.texture)]);
  });
  hook(GPUQueue.prototype, 'submit', (_, [commands]) => { state.events.push(['submit',commands.length]); });
  hook(GPUQueue.prototype, 'onSubmittedWorkDone', async (_, args, promise) => {
    await promise;
    state.events.push(['completed']);
  });
  hook(GPUBuffer.prototype, 'mapAsync', async (buffer, [mode], promise) => {
    await promise;
    state.events.push(['mapped',handle(buffer),mode,buffer.size]);
  });
}

const extractPixels = `
from PIL import Image, ImageGrab
import sys, os
path = sys.argv[1]
x,y,w,h,vw,vh,sw,sh,ox,oy = map(int,sys.argv[2:])
desktop = ImageGrab.grab(xdisplay=os.environ['DISPLAY'])
desktop.save(path+'.desktop.png')
with Image.open(path+'.png') as screenshot:
    for name,img,extent,dx,dy in [('canvas',screenshot,(vw,vh),0,0),('desktop',desktop,(sw,sh),ox,oy)]:
        assert img.size == extent, (name,img.size,extent)
        crop = img.crop((x+dx,y+dy,x+w+dx,y+h+dy)).convert('RGBA')
        with open(path+'.'+name+'.rgba','wb') as out: out.write(crop.tobytes())
`;

async function waitFrame(page, name) {
  await page.waitForFunction(name => {
    const error = document.querySelector('#error')?.textContent;
    if (error) throw Error(error);
    return document.querySelector('#frame')?.textContent === name;
  }, name);
}

async function checkMobileVertexFrames(browser, url, out, frames) {
  const viewport = {width:393, height:851};
  const context = await browser.newContext({viewport, isMobile:true, hasTouch:true, deviceScaleFactor:2.625});
  try {
    const page = await context.newPage();
    await page.addInitScript(observe);
    const session = await context.newCDPSession(page);
    await page.goto(url);
    for (const dpr of [2.625, 1.375]) {
      await session.send('Emulation.setDeviceMetricsOverride',
        {...viewport, mobile:true, deviceScaleFactor:dpr});
      const dir = join(out, 'mobile-' + dpr);
      await mkdir(dir, {recursive:true});
      for (const [name, expected] of frames) {
        await page.locator('#' + name).click();
        await waitFrame(page, name);
        const g = await page.evaluate(async () => {
          await vertexDevice.queue.onSubmittedWorkDone();
          await new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r)));
          const canvas = document.querySelector('canvas'), rect = canvas.getBoundingClientRect();
          const v = visualViewport;
          return {dpr:devicePixelRatio, scale:v.scale, backing:[canvas.width, canvas.height],
            rect:rect.toJSON(), offset:[v.offsetLeft, v.offsetTop], adapter:vertexTrace.adapter};
        });
        const prefix = join(dir, name);
        await writeFile(prefix + '.geometry.json', JSON.stringify(g));
        assert.deepEqual([g.dpr, g.scale, ...g.backing], [dpr, 1, 64, 32]);
        assert.equal(g.adapter.isFallbackAdapter, false);
        assert.match(g.adapter.type, /discrete|integrated/i);
        const [x, y, w, h] = [g.rect.x-g.offset[0], g.rect.y-g.offset[1], g.rect.width, g.rect.height]
          .map(css => Math.round(css * dpr));
        assert.deepEqual([w, h], g.backing);
        // Capture through the session that owns the live metrics override.
        const shot = await session.send('Page.captureScreenshot', {format:'png', fromSurface:true,
          captureBeyondViewport:false, clip:{x:0, y:0, ...viewport, scale:1}});
        const bytes = Buffer.from(shot.data, 'base64');
        await writeFile(prefix + '.png', bytes);
        const surface = png.PNG.sync.read(bytes);
        assert.deepEqual([surface.width, surface.height],
          [Math.round(viewport.width*dpr), Math.round(viewport.height*dpr)]);
        const frame = new png.PNG({width:w, height:h});
        png.PNG.bitblt(surface, frame, x, y, w, h, 0, 0);
        await writeFile(prefix + '.canvas.rgba', frame.data);
        assert.deepEqual(frame.data, expected);
      }
    }
  } finally {
    await context.close();
  }
}

export async function checkVertexFrames(page, cdp, url, out, inputs, perspectiveReplay, offset) {
  await page.addInitScript(observe);
  const errors = [];
  page.on('pageerror', err => errors.push(err.message));
  const session = await page.context().newCDPSession(page);
  const {windowId} = await session.send('Browser.getWindowForTarget');
  await session.detach();
  await cdp.send('Browser.setWindowBounds', {windowId, bounds:{windowState:'fullscreen'}});
  const width = 64, height = 32;
  await checkDocument(page, url, out, inputs, perspectiveReplay, errors, width, height,
    offset ? [offset,'original'] : ['unequal'], !offset);
  if (offset) {
    const before = await page.evaluate(() => [innerWidth, innerHeight]);
    await cdp.send('Browser.setWindowBounds', {windowId, bounds:{windowState:'normal'}});
    await cdp.send('Browser.setWindowBounds', {windowId, bounds:{width:900, height:680}});
    await page.waitForFunction(([w,h]) => innerWidth !== w && innerHeight !== h, before);
    // The sample allocates streams, staging and saved textures at document startup.
    // Reload its double-size canvas in the resized window for two fresh draws.
    await checkDocument(page, new URL('resized.html', url).href, join(out,'resized'), inputs,
      perspectiveReplay, errors, 2 * width, 2 * height, [offset,'resized'], false);
  }
}

async function checkDocument(page, url, out, inputs, perspectiveReplay, errors, width, height, replayArgs, mobile) {
  const frames = new Map();
  const count = perspectiveReplay ? 3 : 6;
  const streamBytes = 4 * count;
  const pitch = width * 4, frameBytes = pitch * height;
  for (const incomplete of perspectiveReplay ? [false] : [false, true]) {
    const dir = join(out, incomplete ? 'incomplete' : 'full');
    await mkdir(dir, {recursive:true});
    if (incomplete) await page.goto(new URL('?incomplete-swap', page.url()).href);
    else await page.goto(url);
    await waitFrame(page, 'original');
    const raw = Buffer.from(await page.evaluate(() => window.readVertexFrames()));
    const trace = await page.evaluate(() => window.vertexTrace);
    await writeFile(join(dir,'trace.json'), JSON.stringify(trace, null, 2));
    console.log(JSON.stringify({adapter:trace.adapter, events:trace.events}));
    assert.equal(trace.adapter.isFallbackAdapter,false);
    assert.match(trace.adapter.type,/discrete|integrated/i);
    assert.ok(trace.adapter.description && trace.adapter.backend && trace.adapter.driver);
    assert.deepEqual(trace.compilations.map(c => c.stage), ['vertex','fragment']);
    assert.ok(trace.compilations.every(c => c.messages.every(m => m.type !== 'error')));
    assert.deepEqual(trace.bound,[0,0]);
    assert.equal(trace.pipelines.length,1);
    const [pipeline] = trace.pipelines;
    assert.deepEqual(pipeline.entries,['main','main']);
    assert.deepEqual(pipeline.buffers,['sint16x2', perspectiveReplay ? 'float32' : 'uint32'].map((format,shaderLocation) => ({
      arrayStride:4, stepMode:'vertex', attributes:[{offset:0,shaderLocation,format}],
    })));
    for (const stage of ['vertex','fragment']) {
      const bytes = Buffer.from(pipeline[stage],'utf8');
      await writeFile(join(dir,stage + '.bound.wgsl'),bytes);
      assert.deepEqual(bytes,await readFile(join(inputs,stage + '.wgsl')));
    }
    for (const stream of ['positions', 'colors']) {
      assert.deepEqual(Buffer.from(trace.uploads[stream + ' upload']), await readFile(join(inputs, stream + '.bin')));
    }
    const events = trace.events;
    const bindings = events.filter(([op]) => op === 'vertex');
    assert.deepEqual(bindings.slice(0,2), bindings.slice(2));
    assert.deepEqual(bindings.slice(0,2).map(([op,slot,id,...rest]) => [slot,...rest]),
      [[0,'positions',0,streamBytes],[1,'colors',0,streamBytes]]);
    assert.notEqual(bindings[0][2],bindings[1][2]);
    const copies = events.filter(([op]) => op === 'readback');
    assert.equal(copies.length,2);
    const [,texture,buffer] = copies[0];
    const uploads = [['upload','positions upload',0,'positions',0,streamBytes],['upload','colors upload',0,'colors',0,streamBytes]];
    const edits = perspectiveReplay ? [['upload','colors upload',12,'colors',4,4]]
      : [['upload','colors upload',12,'colors',0,4], ...(incomplete ? [] : [['upload','colors upload',0,'colors',12,4]])];
    const draw = ['draw',count,1,0,0];
    const bind = ['setPipeline',events.find(([op]) => op === 'setPipeline')[1]];
    const snapshots = events.filter(([op]) => op === 'copy image');
    assert.equal(snapshots.length,3);
    assert.deepEqual(events, [...uploads, bind, ...bindings.slice(0,2), draw,
      ['readback',texture,buffer,0,pitch,[width,height]], ['copy image',texture,snapshots[0][2]],
      ...edits,
      bind, ...bindings.slice(0,2), draw, ['readback',texture,buffer,frameBytes,pitch,[width,height]],
      ['copy image',texture,snapshots[1][2]], ['copy image',snapshots[0][2],texture],
      ['submit',1],['completed'],['mapped',buffer,1,2*frameBytes]]);
    assert.equal(raw.length,2*frameBytes);
    assert.ok(['bgra8unorm','rgba8unorm'].includes(pipeline.target));
    await writeFile(join(dir,'readback.' + pipeline.target),raw);
    const rgba = Buffer.from(raw);
    if (pipeline.target === 'bgra8unorm') {
      for (let p = 0; p < rgba.length; p += 4) [rgba[p],rgba[p+2]] = [raw[p+2],raw[p]];
    }
    await writeFile(join(dir,'readback.rgba'),rgba);
    for (const [index, name] of ['original', perspectiveReplay ? 'edited' : 'swapped'].entries()) {
      const prefix = join(dir,name);
      if (index) await page.locator('#' + name).click();
      await waitFrame(page, name);
      await page.evaluate(() => {
        window.addEventListener('pointermove', e => {
          window.viewportOrigin = [e.screenX-e.clientX, e.screenY-e.clientY];
        }, {once:true});
      });
      await page.mouse.move(5 + index,5);
      const geometry = await page.evaluate(async () => {
        await vertexDevice.queue.onSubmittedWorkDone();
        await new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r)));
        const canvas = document.querySelector('canvas');
        const {x,y,width,height} = canvas.getBoundingClientRect();
        return {x,y,width,height,screen:[screen.width,screen.height],origin:window.viewportOrigin,
          dpr:devicePixelRatio,viewport:[innerWidth,innerHeight],format:canvas.getContext('webgpu').getConfiguration().format};
      });
      await writeFile(prefix + '.geometry.json',JSON.stringify(geometry));
      assert.ok(geometry.origin.every(Number.isInteger));
      assert.deepEqual([geometry.width,geometry.height,geometry.dpr,geometry.format],[width,height,1,pipeline.target]);
      assert.ok(Number.isInteger(geometry.x) && Number.isInteger(geometry.y));
      await page.screenshot({path:prefix + '.png'});
      execFileSync('python3',['-c',extractPixels,prefix,...[geometry.x,geometry.y,width,height,...geometry.viewport,...geometry.screen,...geometry.origin].map(String)]);
      const frame = rgba.subarray(index * frameBytes,(index+1) * frameBytes);
      if (!incomplete) frames.set(name, frame);
      if (incomplete && index) {
        const control = await readFile(join(inputs,'native-incomplete.rgba'));
        assert.deepEqual(frame,control.subarray(frameBytes));
        assert.notDeepEqual(frame,await readFile(join(inputs,name + '.rgba')));
      } else if (!perspectiveReplay) {
        assert.deepEqual(frame,await readFile(join(inputs,name + '.rgba')));
      }
      for (const surface of ['canvas','desktop']) {
        assert.deepEqual(await readFile(prefix + '.' + surface + '.rgba'),frame);
      }
    }
    const final = await page.evaluate(() => window.vertexTrace);
    const lastCopies = final.events.filter(([op]) => op === 'copy image');
    assert.equal(lastCopies.length,4);
    assert.equal(lastCopies[3][1],snapshots[1][2]);
    assert.deepEqual(final.events.slice(events.length).map(([op]) => op),['completed','copy image','submit','completed']);
    await writeFile(join(dir,'presented.json'),JSON.stringify(final.events,null,2));
    if (!incomplete) {
      const refusal = await page.evaluate(async () => {
        const {vertex} = vertexDescriptor;
        const [xy, color] = vertex.buffers;
        const unsigned = {...xy, attributes:[{...xy.attributes[0],format:'uint16x2'}]};
        try {
          await vertexDevice.createRenderPipelineAsync({...vertexDescriptor,
            vertex:{...vertex, buffers:[unsigned,color]}});
        } catch (err) { return {name:err.name,reason:err.reason,message:err.message}; }
        return null;
      });
      await writeFile(join(dir,'unsigned-format.json'),JSON.stringify(refusal,null,2));
      assert.equal(refusal?.name,'GPUPipelineError');
      assert.equal(refusal.reason,'validation');
      assert.match(refusal.message,/Uint16x2/i);
    }
    assert.deepEqual(final.errors,[]);
    assert.deepEqual(errors,[]);
  }
  if (perspectiveReplay) {
    execFileSync(perspectiveReplay, [join(out,'full','readback.rgba'),...replayArgs], {stdio:'inherit'});
  }
  if (mobile) await checkMobileVertexFrames(page.context().browser(), url, out, frames);
  console.log('Both visible frames matched the submitted readback.');
}
