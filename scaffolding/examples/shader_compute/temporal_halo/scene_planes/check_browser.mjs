// Physical receiver. Only the Node side can read the standalone compiler output.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFile, writeFile, mkdir} from 'node:fs/promises';
import {join} from 'node:path';
import {chromium} from '../../../../../playground/node_modules/playwright/index.mjs';

const [wasm, packets, reference, out, slot, measure, baseline] = process.argv.slice(2);
if (!out || !['164','173'].includes(slot) || (measure && measure !== '--measure' && measure !== '--compare') || (measure === '--compare' && !baseline))
  throw Error('usage: check_browser.mjs APP.wasm PACKETS REF.wgsl NEW_DIR EXPECTED_DEPTH_SLOT [--measure | --compare BASELINE.wasm]');
await mkdir(out);
const root = new URL('../../../../../playground/src/', import.meta.url);
const files = new Map([
  ['/scene.wasm', [wasm, 'application/wasm']],
  ['/webgpu.mjs', [new URL('webgpu.mjs', import.meta.url).pathname, 'text/javascript']],
  ...['graphics-imports.mjs','host-bytes.mjs'].map(name => ['/' + name, [new URL(name, root).pathname, 'text/javascript']]),
  ['/initial.bin', [join(packets,'ordinary/initial.bin'), 'application/octet-stream']],
]);
if (measure === '--compare') {
  files.set('/baseline.wasm', [baseline, 'application/wasm']);
  files.set('/compare.mjs', [new URL('compare_browser.mjs', import.meta.url).pathname, 'text/javascript']);
}
const requests = [];
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--use-angle=vulkan',
  '--enable-features=Vulkan','--disable-vulkan-surface','--ignore-gpu-blocklist',
]});
try {
  const page = await browser.newPage();
  await page.route('**/*', route => {
    const {pathname, origin} = new URL(route.request().url());
    requests.push(pathname);
    if (origin === 'http://localhost' && route.request().method() === 'GET') {
      if (pathname === '/') return route.fulfill({contentType:'text/html', body:'', headers:{
        'Cross-Origin-Opener-Policy':'same-origin', 'Cross-Origin-Embedder-Policy':'require-corp',
      }});
      const file = files.get(pathname);
      if (file) return route.fulfill({path:file[0], contentType:file[1]});
    }
    return route.abort();
  });
  await page.goto('http://localhost');
  const result = await page.evaluate(async compare => {
    const {openBorrowedGraphics} = await import('./graphics-imports.mjs');
    const {openScenePlanes} = await import('./webgpu.mjs');
    const adapter = await navigator.gpu.requestAdapter();
    if (!adapter || adapter.info.isFallbackAdapter !== false) throw Error('Physical WebGPU adapter required');
    const device = await adapter.requestDevice({requiredFeatures:compare && adapter.features.has('timestamp-query') ? ['timestamp-query'] : []});
    const errors = [];
    device.addEventListener('uncapturederror', e => errors.push(e.error.message));
    const session = await openBorrowedGraphics(device);
    const width = 13, height = 11, layers = 5, size = [width,height,layers];
    const row = width * 16, pitch = Math.ceil(row/256) * 256;
    const texture = device.createTexture({size, format:'rgba32float', usage:GPUTextureUsage.COPY_DST |
      GPUTextureUsage.COPY_SRC | GPUTextureUsage.STORAGE_BINDING | GPUTextureUsage.TEXTURE_BINDING});
    const buffer = device.createBuffer({size:pitch*height*layers, mappedAtCreation:true,
      usage:GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ});
    new Uint8Array(buffer.getMappedRange()).fill(0xa5);
    buffer.unmap();
    const initial = await (await fetch('initial.bin')).arrayBuffer();
    if (initial.byteLength !== row*height*layers) throw Error('Invalid packet extent');
    const identities = new Map(), groups = new WeakMap(), records = [];
    const views = [1,3,2].map(layer => {
      const view = texture.createView({dimension:'2d', baseArrayLayer:layer, arrayLayerCount:1});
      identities.set(view,{layer, handle:session.borrow(view)});
      return view;
    });
    let pipeline, shader, submitted, layouts = 0, creations = 0;
    const makeShader = device.createShaderModule.bind(device);
    device.createShaderModule = descriptor => {
      if (shader) throw Error('Expected one installed module');
      submitted = descriptor.code;
      return shader = makeShader(descriptor);
    };
    const prepare = device.createComputePipelineAsync.bind(device);
    device.createComputePipelineAsync = async descriptor => {
      if (!shader || descriptor.compute.module !== shader) throw Error('Incorrect pipeline module');
      pipeline = await prepare(descriptor);
      const layout = pipeline.getBindGroupLayout.bind(pipeline);
      pipeline.getBindGroupLayout = index => { layouts++; return layout(index); };
      return pipeline;
    };
    const makeGroup = device.createBindGroup.bind(device);
    device.createBindGroup = descriptor => {
      creations++;
      const group = makeGroup(descriptor);
      groups.set(group, descriptor.entries.map(({binding,resource}) => {
        if (!identities.has(resource)) throw Error('Unrecognized caller view');
        return {binding,...identities.get(resource)};
      }));
      return group;
    };
    device.pushErrorScope('validation');
    const record = await openScenePlanes(session);
    const handles = views.map(v => identities.get(v).handle);
    async function replay(name, draw, trace, descriptor, afterPass) {
      device.queue.writeTexture({texture}, initial, {bytesPerRow:row, rowsPerImage:height}, size);
      let encoder = device.createCommandEncoder();
      const pass = encoder.beginComputePass(descriptor);
      if (trace) {
        const use = pass.setPipeline.bind(pass), bind = pass.setBindGroup.bind(pass), dispatch = pass.dispatchWorkgroups.bind(pass);
        let current;
        const bindings = [];
        pass.setPipeline = value => { current = value; use(value); };
        pass.setBindGroup = (index, group) => { bindings.push({index,entries:groups.get(group)}); bind(index,group); };
        pass.dispatchWorkgroups = (x,y,z) => {
          if (!pipeline || current !== pipeline) throw Error('Unexpected recorded pipeline');
          records.push({name,bindings:[...bindings],dispatch:[x,y,z]});
          dispatch(x,y,z);
        };
      }
      draw(pass);
      pass.end();
      if (afterPass) await afterPass(encoder);
      if (name === 'discard') encoder = device.createCommandEncoder();
      encoder.copyTextureToBuffer({texture}, {buffer,bytesPerRow:pitch,rowsPerImage:height}, size);
      device.queue.submit([encoder.finish()]);
      await device.queue.onSubmittedWorkDone();
      await buffer.mapAsync(GPUMapMode.READ);
      const mapped = new Uint8Array(buffer.getMappedRange());
      const packet = new Uint8Array(initial.byteLength);
      for (let i=0; i<height*layers; ++i) {
        packet.set(mapped.subarray(i*pitch,i*pitch+row), i*row);
        if (mapped.subarray(i*pitch+row,(i+1)*pitch).some(v => v !== 0xa5)) throw Error('Modified row padding');
      }
      buffer.unmap();
      return Array.from(packet);
    }
    const stock = pass => record(pass,...handles,width,height);
    const results = {}, construction = {};
    for (const name of ['ordinary','repeat','swap','discard']) {
      const draw = name === 'swap' ? pass => record(pass,handles[1],handles[0],handles[2],width,height) : stock;
      const before = [layouts,creations];
      results[name] = await replay(name,draw,name !== 'repeat');
      construction[name] = {layouts: layouts-before[0], groups: creations-before[1]};
    }
    if (results.repeat.some((v,i) => v !== results.ordinary[i])) throw Error('Second pass differs');
    delete results.repeat;
    delete pipeline.getBindGroupLayout;
    const validation = await device.popErrorScope();
    if (validation || errors.length) throw Error(validation?.message ?? errors.join('\n'));
    const {vendor, device:id, architecture, description, driver, backend, isFallbackAdapter} = adapter.info;
    // Keep resources live while the Node receiver verifies the mapped bytes.
    window.fixture = {device,shader,submitted,texture,views,stock,replay,errors,width,height, async close() {
      buffer.destroy(); texture.destroy(); await session.finish(false); device.destroy();
    }};
    return {results, records, construction, views:views.map(v => identities.get(v)), submitted,
      adapter:{vendor,id,architecture,description,driver,backend,isFallbackAdapter}, completed:true};
  }, measure === '--compare');
  const shader = Buffer.from(result.submitted);
  assert.deepEqual(shader, await readFile(reference));
  const guest = await readFile(wasm);
  assert.ok(guest.includes(shader));
  const cached = WebAssembly.Module.imports(new WebAssembly.Module(guest)).some(i => i.name === 'webgpu_plane_pair_group');
  for (const [phase,counts] of Object.entries(result.construction)) {
    assert.deepEqual(counts, {layouts:Number(!cached || phase === 'ordinary'),groups:Number(!cached || phase !== 'repeat')},phase);
  }
  await writeFile(join(out,'submitted.wgsl'), shader);
  delete result.submitted;
  const digest = data => createHash('sha256').update(data).digest('hex');
  result.shader = digest(shader);
  const views = result.views;
  assert.deepEqual(views.map(v => v.layer), [1,3,2]);
  assert.equal(new Set(views.map(v => v.handle)).size, 3);
  assert.equal(result.records.length, 3);
  for (const [i,name] of ['ordinary','swap','discard'].entries()) {
    const ids = name === 'swap' ? [1,0,2] : [0,1,2];
    const entries = [100,Number(slot),1].map((binding,j) => ({binding,...views[ids[j]]}));
    assert.deepEqual(result.records[i], {name,bindings:[{index:1,entries}],dispatch:[2,2,1]});
    const packet = Buffer.from(result.results[name]);
    assert.equal(packet.length, 11440);
    const expected = name === 'discard' ? 'ordinary/initial.bin' : name+'/expected.bin';
    assert.deepEqual(packet, await readFile(join(packets,expected)));
    await writeFile(join(out,name+'.bin'),packet);
    result.results[name] = {bytes:packet.length,sha256:digest(packet)};
  }
  assert.deepEqual(requests.sort(), ['/',...files.keys()].filter(p => !['/compare.mjs','/baseline.wasm'].includes(p)).sort());
  result.requests = requests;
  if (measure === '--compare') {
    const checked = await page.evaluate(async slot => {
      const probe = await import('./compare.mjs');
      return probe.qualify(window.fixture,slot);
    }, Number(slot));
    for (const [name,bytes] of Object.entries(checked.packets)) {
      const variant = name.split('/').pop();
      const path = variant === 'discard' ? 'ordinary/initial.bin' : variant + '/expected.bin';
      assert.deepEqual(Buffer.from(bytes), await readFile(join(packets,path)), name);
      checked.packets[name] = digest(Buffer.from(bytes));
    }
    const cdp = await page.context().newCDPSession(page);
    await cdp.send('HeapProfiler.collectGarbage');
    checked.retirement = await page.evaluate(() => window.fixture.retirement());
    assert.deepEqual(checked.retirement, {evicted:false, current:true, releasedPipeline:false, closed:false});
    result.comparison = checked;
    const expected = Object.fromEntries(['ordinary','swap'].map(name => [name,result.results[name].sha256]));
    result.samples = await page.evaluate(async ([slot,expected]) =>
      (await import('./compare.mjs')).measure(window.fixture,slot,expected), [Number(slot),expected]);
  }
  if (measure === '--measure') {
    // Time only after both receivers have passed the physical packet check.
    const control = await page.evaluate(async () => {
      const {device,shader,views,replay} = window.fixture;
      delete device.createBindGroup;
      delete device.createComputePipelineAsync;
      const empty = device.createBindGroupLayout({entries:[]});
      const layout = device.createBindGroupLayout({entries:[
        ...[100,164].map(binding => ({binding,visibility:GPUShaderStage.COMPUTE,texture:{sampleType:'unfilterable-float'}})),
        {binding:1,visibility:GPUShaderStage.COMPUTE,storageTexture:{format:'rgba32float',access:'write-only'}},
      ]});
      const pipeline = await device.createComputePipelineAsync({layout:device.createPipelineLayout({bindGroupLayouts:[empty,layout]}),
        compute:{module:shader,entryPoint:'main'}});
      const record = pass => {
        const group = device.createBindGroup({layout, entries:[100,164,1].map((binding,i) => ({binding,resource:views[i]}))});
        pass.setPipeline(pipeline);
        pass.setBindGroup(0,device.createBindGroup({layout:empty,entries:[]}));
        pass.setBindGroup(1,group);
        pass.dispatchWorkgroups(2,2,1);
      };
      window.fixture.control = record;
      return replay('control',record,false);
    });
    assert.deepEqual(Buffer.from(control), await readFile(join(packets,'ordinary/expected.bin')));
    result.recordTimes = await page.evaluate(async () => {
      const {device,stock,control,errors} = window.fixture;
      device.pushErrorScope('validation');
      const count = 512, batches = [];
      for (let i=0; i<6; i++) {
        const order = i % 2 ? ['guest','control'] : ['control','guest'];
        for (const name of order) {
          const pass = device.createCommandEncoder().beginComputePass();
          const draw = name === 'guest' ? stock : control;
          const start = performance.now();
          for (let j=0; j<count; j++) draw(pass);
          batches.push({name,count,ms:performance.now()-start,warmup:i===0});
          pass.end();
        }
      }
      const error = await device.popErrorScope();
      if (error || errors.length) throw Error(error?.message ?? errors.join('\n'));
      return batches;
    });
  }
  await page.evaluate(() => window.fixture.close());
  await writeFile(join(out,'device.json'), JSON.stringify({...result, chromium:browser.version()},null,2)+'\n');
} finally { await browser.close(); }
