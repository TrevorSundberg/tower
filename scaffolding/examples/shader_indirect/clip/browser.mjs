// Device transport. All shader source comes from the checked Tower emitter.
import assert from 'node:assert/strict';
import {readFile, writeFile} from 'node:fs/promises';
import {resolve, basename} from 'node:path';
import {fileURLToPath} from 'node:url';
import {builtinModulePaths} from '../../../../playground/scripts/linux-tool.mjs';
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';
const [reactors, cases, resources] = process.argv.slice(2);
if (!resources) throw Error('usage: node browser.mjs REACTOR_DIR CASE_DIR INSTALLED_RESOURCE_ROOT');
const text = path => readFile(path, 'utf8');
const builtins = Object.fromEntries(await Promise.all(
  builtinModulePaths(fileURLToPath(new URL('../../../', import.meta.url))).map(async path =>
    [path.slice(0, -6), await text(resolve(resources, path))])));
const shaderDir = new URL('../shaders/', import.meta.url);
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--ignore-gpu-blocklist',
  '--enable-features=Vulkan','--disable-vulkan-surface','--use-angle=vulkan',
  ...(process.env.DAWN_DUMP ? ['--enable-dawn-features=dump_shaders','--enable-logging=stderr'] : [])]});
try {
  const page = await browser.newPage();
  const assembly = [];
  page.on('console', message => {
    const prefix = '/* Dumped SPIRV disassembly */';
    const value = message.text();
    if (value.startsWith(prefix)) assembly.push(value.slice(prefix.length).trim()+'\n');
  });
  await page.route('http://localhost/**', async route => {
    const path = new URL(route.request().url()).pathname;
    if (path === '/') return route.fulfill({contentType:'text/html', body:'<!doctype html>'});
    if (/^\/tower-(llvm|cross)\.wasm$/.test(path)) {
      return route.fulfill({contentType:'application/wasm',path:resolve(reactors, basename(path))});
    }
    if (!/^\/[a-z0-9-]+\.mjs$/.test(path)) return route.abort();
    return route.fulfill({contentType:'text/javascript',body:await readFile(new URL(
      '../../../../playground/src/'+basename(path), import.meta.url))});
  });
  await page.goto('http://localhost/');
  for (const reactor of ['llvm','cross']) {
    await page.evaluate(async ({reactor,builtins}) => {
      const {loadLLVM} = await import('/llvm-host.mjs');
      window.compiler = await loadLLVM(await (await fetch('/tower-'+reactor+'.wasm')).arrayBuffer(),undefined,
        builtins.foundation,undefined,builtins.bedrock,{tower:builtins.tower,builtins});
    },{reactor,builtins});
    const controls = await text(new URL('controls.tower',import.meta.url));
    const legacy = await text(new URL('location_vertex.tower',shaderDir));
    const checked = await page.evaluate(({controls,legacy}) => {
      const emit = (source,entry) => window.compiler.compileShader(source,{entry,stage:'vertex',deviceEntry:'vs'});
      const failures = ['mixed','nonliteral','quotient_zero','remainder_zero','subnormal','conditional_store']
        .map(entry=>emit(controls,entry).error);
      return {legacy:emit(legacy,'vertex'),failures};
    },{controls,legacy});
    assert.equal(checked.legacy.varying,'flat u32 at 15');
    assert.match(checked.legacy.wgsl,/extractBits/);
    const reasons = [/x,y,z,w i16 or f32/,/nonzero u32 literal/,/nonzero u32 literal/,/nonzero u32 literal/,/normal f32 literal/,/conditional clip stores/];
    reasons.forEach((reason,i)=>assert.match(checked.failures[i],reason));
    for (const scene of ['stock','edit']) {
      const dir = resolve(cases,scene);
      for (const flip of [true,false]) {
        const input = {vertex:await text(dir+'/vertex.tower'), fragment:await text(new URL('location_fragment.tower',shaderDir)),flip};
        assembly.length = 0;
        const result = await page.evaluate(async ({vertex,fragment,flip}) => {
          function stage(source, entry, stage, deviceEntry) {
            const r = window.compiler.compileShader(source,{entry,stage,deviceEntry,flipY:flip});
            if (r.status === 'error') throw Error(r.error);
            if (r.varying !== 'flat u32 at 15') throw Error('Unexpected checker interface '+r.varying);
            return r.wgsl;
          }
          const vs = stage(vertex,'fire_vertex','vertex','main');
          const fs = stage(fragment,'pixel','fragment','main');
          const adapter = await navigator.gpu.requestAdapter();
          if (!adapter || adapter.info.isFallbackAdapter) throw Error('Hardware WebGPU adapter required');
          const device = await adapter.requestDevice();
          try {
            device.pushErrorScope('validation');
            const module = async code => {
              const shader = device.createShaderModule({code});
              const info = await shader.getCompilationInfo();
              if (info.messages.length) throw Error(info.messages.map(m=>m.message).join('\n'));
              return shader;
            };
            const pipeline = await device.createRenderPipelineAsync({layout:'auto',
              vertex:{module:await module(vs),entryPoint:'main',buffers:[]},
              fragment:{module:await module(fs),entryPoint:'main',targets:[{format:'rgba8unorm'}]}});
            const texture = device.createTexture({size:[16,16],format:'rgba8unorm',
              usage:GPUTextureUsage.COPY_SRC|GPUTextureUsage.RENDER_ATTACHMENT});
            const readback = device.createBuffer({size:4096, usage:GPUBufferUsage.MAP_READ|GPUBufferUsage.COPY_DST});
            const enc = device.createCommandEncoder();
            const pass = enc.beginRenderPass({colorAttachments:[{view:texture.createView(),loadOp:'clear',storeOp:'store',
              clearValue:[17/255,34/255,51/255,1]}]});
            pass.setPipeline(pipeline); pass.draw(3,16); pass.end();
            enc.copyTextureToBuffer({texture},{buffer:readback,bytesPerRow:256},[16,16]);
            device.queue.submit([enc.finish()]); await device.queue.onSubmittedWorkDone();
            await readback.mapAsync(GPUMapMode.READ);
            const bytes = new Uint8Array(readback.getMappedRange());
            const frame = Array.from({length:16},(_,i)=>Array.from(bytes.subarray(256*i,256*i+64))).flat();
            readback.unmap();
            const error = await device.popErrorScope();
            if (error) throw Error(error.message);
            return {vs,fs,frame,adapter:Object.fromEntries(['vendor','description','device','backend','driver','isFallbackAdapter']
              .map(key=>[key,adapter.info[key]]))};
          } finally { device.destroy(); }
        },input);
        const label = reactor+(flip?'-flip':'-native');
        await writeFile(dir+'/'+label+'.wgsl',result.vs);
        await writeFile(dir+'/'+label+'.rgba',Buffer.from(result.frame));
        const frame = await readFile(dir+'/oracle.rgba');
        const expected = flip ? frame : Buffer.concat(Array.from({length:16},(_,r)=>frame.subarray((15-r)*64,(16-r)*64)));
        assert.deepEqual(Buffer.from(result.frame), expected);
        if (process.env.DAWN_DUMP) {
          for (const stage of ['Vertex','Fragment']) {
            const matches = assembly.filter(text=>text.includes('OpEntryPoint '+stage+' '));
            assert.equal(matches.length,1,stage+' device disassembly');
            await writeFile(dir+'/'+label+'-'+stage+'.spvasm',matches[0]);
          }
        }
        console.log(JSON.stringify({scene,reactor,flip,adapter:result.adapter,queueCompleted:true}));
      }
    }
  }
} finally { await browser.close(); }
