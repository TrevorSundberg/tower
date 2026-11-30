// Headed Chromium transport, WebGPU call observation and compositor capture.
import {chromium} from '../../../playground/node_modules/playwright/index.mjs';
import {execFileSync} from 'node:child_process';
import {mkdir, mkdtemp, readFile, rm, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {tmpdir} from 'node:os';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';

const [url,out,fixture,mode] = process.argv.slice(2);
if (!['defaults','hardware'].includes(mode)) throw Error('Usage: URL OUTPUT NATIVE_FIXTURE defaults|hardware');
const flat = new URL(url).searchParams.has('flat');
const digest = bytes => createHash('sha256').update(bytes).digest('hex');
const save = (name, bytes) => writeFile(join(out,name),bytes);
const json = (name,value) => save(name,JSON.stringify(value,null,2));
await mkdir(out,{recursive:true});
const profile = await mkdtemp(join(tmpdir(),'tower-indirect-'));
const args = ['--no-sandbox','--disable-dev-shm-usage','--disable-background-networking',
  '--no-first-run','--remote-debugging-pipe','--no-startup-window','--user-data-dir=' + profile];
if (mode === 'hardware') args.push('--enable-unsafe-webgpu','--enable-webgpu-developer-features',
  '--ignore-gpu-blocklist','--enable-features=Vulkan','--disable-vulkan-surface','--use-angle=vulkan');
let browser, page;
const errors = [];
try {
  await json('launch.json',{executable:process.env.CHROMIUM,args,display:process.env.DISPLAY,
    icd:process.env.VK_DRIVER_FILES ?? null});
  browser = await chromium.launch({headless:false, executablePath:process.env.CHROMIUM, ignoreDefaultArgs:true,args});
  const cdp = await browser.newBrowserCDPSession();
  await json('system.json',await cdp.send('SystemInfo.getInfo'));
  await json('version.json',await cdp.send('Browser.getVersion'));
  page = await browser.newPage({viewport:{width:850,height:680},deviceScaleFactor:1});
  page.on('pageerror',e => errors.push(e.message));
  await page.addInitScript(() => {
    const t = window.observed = {events:[],modules:{},adapter:null,alignment:null};
    if (!navigator.gpu) return;
    const ids = new WeakMap();
    let serial = 0;
    function id(object) {
      if (!ids.has(object)) ids.set(object,++serial);
      return ids.get(object);
    }
    const log = (...args) => t.events.push(args);
    function observe(type,method,details) {
      const call = type.prototype[method];
      type.prototype[method] = function(...args) {
        const result = call.apply(this,args);
        log(method,...details.call(this,args,result));
        return result;
      };
    }
    const request = GPUAdapter.prototype.requestDevice;
    GPUAdapter.prototype.requestDevice = async function(...args) {
      t.adapter = Object.fromEntries(['vendor','architecture','description','device','backend','type','driver',
        'isFallbackAdapter'].map(k => [k,this.info[k]]));
      const device = await request.apply(this,args);
      t.alignment = device.limits.minStorageBufferOffsetAlignment;
      device.addEventListener('uncapturederror',e => log('uncaptured',e.error.message));
      return device;
    };
    observe(GPUDevice,'createShaderModule',([d],module) => { t.modules[d.label] = d.code; return [d.label,id(module)]; });
    const pipeline = GPUDevice.prototype.createRenderPipelineAsync;
    GPUDevice.prototype.createRenderPipelineAsync = async function(descriptor) {
      const result = await pipeline.call(this,descriptor);
      log('createRenderPipelineAsync',id(result),id(descriptor.vertex.module),id(descriptor.fragment.module));
      // Pair the checked flat fragment with the existing position-only vertex on this device.
      window.checkMismatch = async code => {
        const vertex = this.createShaderModule({label:'position-only control',code});
        const info = await vertex.getCompilationInfo();
        if (info.messages.some(m => m.type === 'error')) throw Error('Control vertex failed compilation');
        try {
          await pipeline.call(this,{...descriptor,vertex:{...descriptor.vertex,module:vertex}});
        } catch (error) {
          return {name:error.name,reason:error.reason,message:error.message};
        }
        throw Error('Position-only vertex linked to flat fragment');
      };
      return result;
    };
    observe(GPUDevice,'createBuffer',([d],b) => [id(b),d.label,d.size,d.usage]);
    observe(GPUDevice,'createBindGroup',([d],g) => {
      const r = d.entries[0].resource;
      return [id(g),id(r.buffer),r.offset ?? 0,r.size ?? r.buffer.size];
    });
    observe(GPUQueue,'writeBuffer',([b,off,data]) => [id(b),off,data.byteLength]);
    observe(GPUCommandEncoder,'copyBufferToBuffer',a => [id(a[0]),a[1],id(a[2]),a[3],a[4]]);
    for (const type of [GPUComputePassEncoder,GPURenderPassEncoder]) {
      observe(type,'setPipeline',([p]) => [id(p)]);
      observe(type,'setBindGroup',([index,g]) => [index,id(g)]);
      observe(type,'end',() => []);
    }
    observe(GPUComputePassEncoder,'dispatchWorkgroups',a => a);
    const draw = GPURenderPassEncoder.prototype.drawIndirect;
    GPURenderPassEncoder.prototype.drawIndirect = function(b,off) {
      if (window.directControl !== undefined) {
        this.draw(window.directControl);
        log('direct control',window.directControl);
      } else {
        draw.call(this,b,off);
        log('drawIndirect',id(b),off);
      }
    };
    observe(GPUCommandEncoder,'copyTextureToBuffer',([,dst]) => [id(dst.buffer),dst.offset,dst.bytesPerRow]);
    observe(GPUQueue,'submit',([commands]) => [commands.length]);
    for (const [type,method] of [[GPUQueue,'onSubmittedWorkDone'],[GPUBuffer,'mapAsync']]) {
      const call = type.prototype[method];
      type.prototype[method] = async function(...args) {
        await call.apply(this,args);
        log(method,...args);
      };
    }
    observe(GPUBuffer,'getMappedRange',a => a);
    observe(GPUBuffer,'unmap',function() { return [id(this)]; });
    observe(GPUBuffer,'destroy',function() { return [id(this)]; });
    observe(GPUCanvasContext,'unconfigure',() => []);
    observe(GPUDevice,'destroy',() => ['device']);
    const pop = GPUDevice.prototype.popErrorScope;
    GPUDevice.prototype.popErrorScope = async function() {
      const error = await pop.call(this);
      log('popErrorScope',error?.constructor.name,error?.message);
      return error;
    };
  });
  await page.goto(url);
  await page.waitForFunction(() => !!window.indirectReady);
  await page.evaluate(async () => { await window.indirectReady; });
  const initial = await page.evaluate(() => window.observed);
  await json('initial.json',initial);
  if (mode === 'hardware') {
    assert.equal(initial.adapter.isFallbackAdapter,false);
    assert.match(initial.adapter.backend,/vulkan/i);
    assert.match(initial.adapter.type,/discrete/i);
  }
  const stages = flat ? ['flat_vertex','flat_fragment'] : ['triangle','draw_color'];
  for (const name of ['count',...stages]) {
    const path = 'shaders/' + name + '.wgsl';
    const bytes = Buffer.from(initial.modules[path]);
    assert.deepEqual(bytes,await readFile(new URL(path,import.meta.url)));
    await save(name + '.consumed.wgsl',bytes);
    console.log(path,digest(bytes));
  }
  const command = initial.events.find(e => e[0] === 'createBuffer' && e[2] === 'draw command');
  const seeds = initial.events.find(e => e[0] === 'createBuffer' && e[2] === 'count inputs');
  const storage = initial.events.find(e => e[0] === 'createBindGroup' && e[2] === command[1]);
  const uniform = initial.events.find(e => e[0] === 'createBindGroup' && e !== storage);
  const pipelines = initial.events.filter(e => e[0] === 'setPipeline');
  const raster = initial.events.find(e => e[0] === 'createRenderPipelineAsync');
  assert.deepEqual(raster.slice(1),[pipelines[1][1],...stages.map(name => initial.events.find(e =>
    e[0] === 'createShaderModule' && e[1] === 'shaders/' + name + '.wgsl')[2])]);
  if (flat) {
    assert.equal(uniform,undefined);
    assert.ok(initial.events.every(e => e[0] !== 'createBuffer' || !(e[4] & 64))); // UNIFORM
    for (const stage of stages)
      assert.match(initial.modules['shaders/' + stage + '.wgsl'],/@location\(0\) @interpolate\(flat\) \w+: u32/);
    const control = await readFile(new URL('shaders/triangle.wgsl',import.meta.url),'utf8');
    const mismatch = await page.evaluate(code => window.checkMismatch(code),control);
    await json('mismatch.json',mismatch);
    assert.equal(mismatch.name,'GPUPipelineError');
    assert.equal(mismatch.reason,'validation');
    assert.match(mismatch.message,/location[^\n]*0/i);
  }
  assert.deepEqual(command.slice(3),[284,396]);
  assert.deepEqual(storage.slice(3),[256,4]);
  assert.equal(256 % initial.alignment,0);

  async function events() { return page.evaluate(() => window.observed.events.splice(0)); }
  await events();
  await page.evaluate(async () => (await window.indirectReady).negative());
  const refusal = await events();
  await json('refusal.json',refusal);
  assert.deepEqual(refusal.filter(e => e[0] === 'submit'),[]);
  assert.equal(refusal.find(e => e[0] === 'popErrorScope')[1],'GPUValidationError');
  assert.match(refusal.find(e => e[0] === 'popErrorScope')[2],/usage[\s\S]*indirect/i);
  for (const size of ['720x450','511x293']) {
    await page.locator('#size').evaluate((e,v) => { e.value = v; },size);
    for (const [index,enabled] of [0,1,1,0].entries()) {
      const prefix = size + '-' + index + '-' + (enabled ? 'triangle' : 'clear');
      const first = flat && index >= 2 ? 4 : 0;
      if (flat) await page.locator('#first').evaluate((e,v) => { e.value = String(v); },first);
      const result = await page.evaluate(async input => {
        const {bytes,...frame} = await (await window.indirectReady).draw(input);
        await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)));
        return {...frame,raw:bytes.toBase64()};
      },enabled);
      const {width,height,length,stride,pixelsOffset,commandBytes,raw,count} = result;
      const history = await events();
      await json(prefix + '.events.json',history);
      const staging = history[0][1];
      assert.deepEqual(history,[
        ['createBuffer',staging,'frame readback',length,9],
        ['copyBufferToBuffer',seeds[1],4*enabled,command[1],256,4],
        ...(flat ? [['copyBufferToBuffer',seeds[1],first === 4 ? 8 : 0,command[1],264,4]] : []),
        pipelines[0],['setBindGroup',0,storage[1]],['dispatchWorkgroups',1],['end'],
        pipelines[1],...(flat ? [] : [['setBindGroup',0,uniform[1]]]),['drawIndirect',command[1],256],['end'],
        ['copyBufferToBuffer',command[1],0,staging,0,commandBytes],
        ['copyTextureToBuffer',staging,pixelsOffset,stride],['submit',1],['onSubmittedWorkDone'],
        ['mapAsync',1,0,length],['getMappedRange',0,length],['unmap',staging],['destroy',staging]]);
      assert.equal(count,enabled ? 3 : 0);
      const mapped = Buffer.from(raw,'base64');
      await save(prefix + '.map',mapped);
      const expectedPacket = execFileSync(fixture,[(enabled ? 'three' : 'zero') + (first ? '_four' : '')]);
      assert.deepEqual(mapped.subarray(0,commandBytes),expectedPacket);
      assert.equal(mapped.length,length);
      assert.equal(size,width + 'x' + height);
      const triangle = flat ? (first ? 'flat-four' : 'flat-zero') : 'triangle';
      const oracle = execFileSync(fixture,[enabled ? triangle : 'clear',String(width),String(height)],
        {maxBuffer:width*height*4 + 4096});
      for (let y=0;y<height;y++) {
        const start = pixelsOffset + y*stride;
        if (!mapped.subarray(start,start+width*4).equals(oracle.subarray(y*width*4,(y+1)*width*4)))
          throw Error('GPU row mismatch at ' + prefix + ' y=' + y);
      }
      const png = join(out,prefix + '.png');
      await page.locator('canvas').screenshot({path:png});
      const pixels = execFileSync('python3',['-c',
        'from PIL import Image; import sys; im=Image.open(sys.argv[1]); assert im.size==tuple(map(int,sys.argv[2:])); sys.stdout.buffer.write(im.convert("RGBA").tobytes())',
        png,String(width),String(height)],{maxBuffer:oracle.length+4096});
      if (!pixels.equals(oracle)) throw Error('Compositor pixel mismatch at ' + prefix);
      if (size === '720x450' && (index < 2 || flat && index === 2)) {
        await page.screenshot({path:join(out,prefix + '.page.png')});
        execFileSync('python3',['-c',
          'from PIL import ImageGrab; import os,sys; ImageGrab.grab(xdisplay=os.environ["DISPLAY"]).save(sys.argv[1])',
          join(out,prefix + '.desktop.png')]);
      }
      await save(prefix + '.cpu.rgba',oracle);
      console.log(prefix,'firstVertex',first,'count',count,'mapped',mapped.length,digest(mapped),'pixels',digest(pixels));
    }
  }

  // On the same live device replace only the indirect call with the known direct draw.
  // Each sample includes encoding, submission, queue completion, mapping, copying and disposal.
  const cpu = {};
  for (const size of ['511x293','720x450']) {
    cpu[size] = [];
    for (const suffix of ['0-clear','1-triangle'])
      cpu[size].push((await readFile(join(out,size + '-' + suffix + '.cpu.rgba'))).toString('base64'));
  }
  const samples = await page.evaluate(async cpu => {
    const api = await window.indirectReady;
    const samples = [];
    const first = document.querySelector('#first');
    first.value = '0';
    for (const size of ['511x293','720x450']) {
      document.querySelector('#size').value = size;
      const references = cpu[size].map(s => Uint8Array.fromBase64(s));
      for (let i=0;i<8;i++) {
        for (const direct of (Math.floor(i/2)%2 ? [false,true] : [true,false])) {
          const enabled = i % 2;
          window.directControl = direct ? enabled*3 : undefined;
          const start = performance.now();
          const {bytes,pixelsOffset,stride,width,height} = await api.draw(enabled);
          const ms = performance.now()-start;
          const reference = references[enabled];
          for (let y=0;y<height;y++) {
            const start = pixelsOffset + y*stride;
            const row = bytes.subarray(start,start+width*4);
            if (!row.every((v,x) => v === reference[y*width*4+x]))
              throw Error(JSON.stringify({size,i,direct,enabled,y}));
          }
          samples.push({size,i,direct,enabled,ms});
        }
      }
    }
    delete window.directControl;
    return samples;
  },cpu);
  await json('paired.json',samples);
  await json('timing-events.json',await events());
  await page.evaluate(async () => (await window.indirectReady).close());
  const retired = await events();
  await json('retire.json',retired);
  assert.deepEqual(retired,[['onSubmittedWorkDone'],['unconfigure'],
    ...initial.events.filter(e => e[0] === 'createBuffer' && e[2] !== 'frame readback').reverse().map(e => ['destroy',e[1]]),
    ['destroy','device']]);
  assert.deepEqual(errors,[]);
} finally {
  try {
    if (page && !page.isClosed()) await json('last-state.json',await page.evaluate(() => ({secure:isSecureContext,
      webgpu:!!navigator.gpu,status:document.querySelector('#status')?.textContent,observed:window.observed})));
  } finally {
    try { await browser?.close(); }
    finally { await rm(profile,{recursive:true,force:true}); }
  }
}
