import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFile, mkdir, writeFile, stat, readdir} from 'node:fs/promises';
import {join, resolve} from 'node:path';
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';

const out = resolve(process.argv[2]);
const reference = join(out,'reference/publication/physical');
const pin = join(out,'reference/inputs');
const frozen = JSON.parse(await readFile(join(reference,'device.json')));
const evidence = join(out,'physical');
await mkdir(evidence);
const here = path => new URL(path,import.meta.url).pathname;
const hostFiles = ['scene_mip.mjs','scene_planes.mjs','array_mip.mjs','graphics-imports.mjs','host-bytes.mjs'];
const digest = data => createHash('sha256').update(data).digest('hex');
const browser = await chromium.launch({executablePath:process.env.CHROMIUM,args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--use-angle=vulkan',
  '--enable-features=Vulkan','--disable-vulkan-surface','--ignore-gpu-blocklist',
]});

async function check(variant, compare = false) {
  const page = await browser.newPage();
  const alternate = variant === 'extent';
  const levels = alternate ? [[8,19,5],[4,9,5]] : [[13,11,5],[6,5,5]];
  const input = alternate ? join(out,'extent') : pin;
  const install = join(out,'install',alternate ? 'stock' : variant);
  const inventory = [...hostFiles,'scene_mip.wasm'];
  assert.deepEqual((await readdir(install)).sort(),inventory.sort());
  const files = Object.fromEntries(inventory.map(name => [name,join(install,name)]));
  Object.assign(files,{
    'device.mjs':here('device.mjs'), 'initial.bin':join(input,'initial.bin'), 'upload.bin':join(input,'upload.bin'),
  });
  if (compare) {
    for (const name of inventory) files['baseline/'+name] = join(out,'prior/install/stock',name);
  }
  const label = compare ? 'comparison' : variant;
  const requests = [], opens = [], receipts = [], samples = [];
  await page.route('**/*',route => {
    const {origin,pathname} = new URL(route.request().url());
    const name = pathname.slice(1);
    requests.push(pathname);
    if (origin !== 'http://localhost' || route.request().method() !== 'GET') return route.abort();
    if (!name) return route.fulfill({contentType:'text/html',body:'',headers:{
      'Cross-Origin-Opener-Policy':'same-origin','Cross-Origin-Embedder-Policy':'require-corp',
    }});
    if (!Object.hasOwn(files,name)) return route.abort();
    const contentType = name.endsWith('.mjs') ? 'text/javascript' : name.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream';
    return route.fulfill({path:files[name],contentType});
  });
  await page.goto('http://localhost');
  const adapter = await page.evaluate(async args => (await import('./device.mjs')).setup(...args),[compare,levels]);
  let moduleIndex = 0;
  async function open(legacy, observed) {
    const start = requests.length;
    const {openMs,shaders,viewCount} = await page.evaluate(old => window.openFixture(old),legacy);
    const fetched = requests.slice(start);
    assert.deepEqual(fetched,legacy ? ['/baseline/scene_mip.wasm'] : ['/scene_mip.wasm']);
    if (observed) {
      assert.equal(viewCount,5);
      const expected = [variant === 'depth' ? join(out,'depth.wgsl') : join(pin,'scene.wgsl'),
        variant === 'group' ? join(out,'group.wgsl') : join(pin,variant === 'eighth' ? 'eighth.wgsl' : 'stock.wgsl')];
      const modules = [];
      assert.equal(shaders.length,moduleIndex+2);
      for (const [i,file] of expected.entries()) {
        const data = Buffer.from(shaders[moduleIndex+i]);
        assert.deepEqual(data,await readFile(file));
        await writeFile(join(evidence,label+'-'+(legacy?'js':'tower')+'-'+i+'.wgsl'),data);
        modules.push({bytes:data.length,sha256:digest(data)});
      }
      opens.push({legacy,openMs,fetched,viewCount,modules});
    }
    return openMs;
  }

  async function checkBuffers(bytes,expected,control,legacy,save) {
    const {name,discard} = expected, omitted = name === 'omitted', swapped = control === 'swapped';
    const buffers = [];
    for (const [i,ref] of expected.buffers.entries()) {
      const data = Buffer.from(bytes[i]);
      const size = levels[i];
      const cpuFile = swapped ? join(out,i ? 'swap-quarter.bin' : 'swap.bin') :
        join(input,i ? (discard ? 'upload' : name)+'.bin' : (discard || omitted ? 'initial.bin' : 'expected.bin'));
      const cpu = await readFile(cpuFile);
      const wanted = Buffer.alloc(256+256*size[1]*size[2]+32,0xa5);
      const stride = size[0]*16;
      assert.equal(cpu.length,stride*size[1]*size[2]);
      for (let row=0; row<size[1]*size[2]; row++)
        cpu.copy(wanted,256+row*256,row*stride,(row+1)*stride);
      assert.deepEqual(data,wanted,variant+' '+control+' CPU level '+i);
      if (!swapped && !alternate) assert.deepEqual(data,await readFile(join(reference,ref.file)),variant+' '+control+' prior device level '+i);
      if (save) {
        const file = [label,legacy?'js':'tower',control,i].join('-')+'.mapped';
        await writeFile(join(evidence,file),data);
        buffers.push({file,bytes:data.length,sha256:digest(data),texelSha256:digest(cpu)});
      }
    }
    return buffers;
  }

  async function replay(control, legacy, traced) {
    const omitted = control === 'omitted', discard = control === 'discard';
    const name = omitted || variant === 'without_scene' ? 'omitted' : variant === 'eighth' ? 'eighth' : 'quarter';
    const expected = frozen.receipts.find(r => r.name===name && r.discard===discard);
    const swapped = control === 'swapped';
    const {bytes,calls,events,construction,...times} = await page.evaluate(
      args => window.replay(...args),[omitted,discard,swapped]);
    if (traced) {
      assert.equal(construction.views,omitted ? 2 : 0);
      assert.deepEqual(calls, omitted ? ['record_selected_level'] :
        legacy ? ['record_scene','record_selected_level'] : ['record_scene_mip']);
      const trace = structuredClone(expected.events);
      const oldEncoder = trace[2].encoder;
      const encoder = events[2].encoder;
      assert.ok(Number.isInteger(encoder));
      // Compare identities relative to the encoder and the two newly observed modules.
      for (const event of trace) {
        if ('encoder' in event) event.encoder += encoder-oldEncoder;
        if (event.encoders) event.encoders = event.encoders.map(id => id+encoder-oldEncoder);
        if (event.op === 'dispatch') {
          if (alternate) event.grid = event.index===1 ? [1,3,1] : [1,2,5];
          event.shader = moduleIndex+(event.index===0 ? 1 : 0);
          if (variant==='group' && event.index===0) {
            event.index = 2;
            [event.bindings[0].binding,event.bindings[1].binding] = [13,9];
          }
          if (swapped && event.index===1)
            [event.bindings[0].view.baseArrayLayer,event.bindings[1].view.baseArrayLayer] = [3,1];
          if (variant==='depth' && event.index===1) event.bindings[1].binding = 173;
        }
      }
      assert.deepEqual(events,trace);
    }
    const buffers = await checkBuffers(bytes,expected,control,legacy,traced);
    if (traced) receipts.push({legacy,control,calls,events,construction,buffers});
    return times;
  }
  await open(false,true);
  await replay('composed',false,true);
  let recovery;
  if (!compare && variant==='stock') {
    recovery = await page.evaluate(() => window.checkRecovery());
    assert.deepEqual(recovery.entries,['record_scene_mip']);
    assert.deepEqual(recovery.events.map(e => e.op),['begin','dispatch','end','begin','end']);
    assert.equal(new Set(recovery.events.map(e => e.encoder)).size,1);
    await replay('recovered',false,true);
  }
  if (!mode && !compare && ['stock','depth'].includes(variant)) await replay('swapped',false,true);
  if (!compare && variant==='stock') {
    await replay('omitted',false,true);
    await replay('discard',false,true);
  }
  const cycles = [];
  let finalCounts;
  if (!compare && variant==='stock') {
    const release = mode !== '--recorder-baseline';
    const expected = frozen.receipts.find(r => r.name==='quarter' && !r.discard);
    for (let i=0; i<4; i++) {
      const row = await page.evaluate(args => window.replaceTarget(...args),[release,true,!!(i%2)]);
      assert.equal(new Set([...row.survivorIds,...cycles.flatMap(c => c.ids),...row.ids]).size,5*(i+2));
      assert.deepEqual(row.before,[5,...Array(i).fill(release?0:5),5]);
      assert.deepEqual(row.after,[5,...Array(i+1).fill(release?0:5)]);
      // Every mip dispatch constructs a layout and group. The first scene
      // dispatch also needs a layout after eviction, or a group on a key miss.
      assert.deepEqual(row.survivor.construction,{views:0,layouts:release && !(i%2)?2:1,groups:i%2?1:2});
      assert.deepEqual(row.repeat.construction,{views:0,layouts:1,groups:1});
      for (const key of ['replaced','survivor','repeat']) {
        const {bytes,construction,recordMs,events} = row[key];
        const target = key === 'replaced' ? i+1 : 0;
        const submits = events.filter(e => e.op==='submit');
        assert.equal(submits.length,1);
        const [encoder] = submits[0].encoders;
        const work = events.filter(e => e.encoder===encoder);
        assert.deepEqual(work.filter(e => e.op==='dispatch').map(e => e.bindings.map(b => b.view.texture)),
          [[target,target,target],[target,target]]);
        assert.deepEqual(work.filter(e => e.op==='copy').map(e => e.texture),[target,target]);
        if (release && key==='replaced') {
          const index = events.findIndex(e => e.op==='release');
          assert.ok(index > events.findLastIndex(e => e.op==='dispatch') && index < events.findIndex(e => e.op==='copy'));
        }
        row[key] = {construction,recordMs,events,buffers:await checkBuffers(bytes,expected,'cycle'+i+'-'+key,false,true)};
      }
      cycles.push(row);
    }
    if (release) {
      finalCounts = await page.evaluate(() => window.releaseSurvivor());
      assert.deepEqual(finalCounts,[0,0,0,0,0,5]);
    }
    if (mode) {
      await page.evaluate(() => window.stopTrace());
      await open(false,false);
      for (let i=0; i<=12; i++) {
        const row = await page.evaluate(release => window.replaceTarget(release,false,false),release);
        const sample = {i,setupMs:row.setupMs,releaseMs:row.releaseMs};
        for (const key of ['replaced','survivor','repeat']) {
          const {bytes,recordMs} = row[key];
          await checkBuffers(bytes,expected,'timed',false,false);
          sample[key] = recordMs;
        }
        samples.push(sample);
      }
    }
  }
  if (compare) {
    moduleIndex += 2;
    await open(true,true);
    await replay('composed',true,true);
    await page.evaluate(() => window.stopTrace());
    for (let sample=0; sample<=12; sample++) {
      for (const legacy of sample%2 ? [true,false] : [false,true]) {
        const openMs = await open(legacy,false);
        const times = await replay('composed',legacy,false);
        const repeat = await replay('composed',legacy,false);
        samples.push({sample,legacy,openMs,...times,repeat});
      }
    }
  }
  await page.evaluate(() => window.closeFixture());
  assert.deepEqual(new Set(requests),new Set(['/',...Object.keys(files).map(k => '/'+k)]));
  const wasmBytes = {};
  for (const [url,path] of Object.entries(files)) if (url.endsWith('.wasm')) wasmBytes[url] = (await stat(path)).size;
  await page.close();
  return {variant,compare,adapter,wasmBytes,opens,receipts,recovery,cycles,finalCounts,requests,samples,completed:true,validationErrors:0};
}

const mode = ['--recorder-baseline','--recorder-release'].includes(process.argv[3]) && process.argv[3];
try {
  const runs = [];
  const stockOnly = mode || process.argv[3] === '--stock-only';
  const extentOnly = process.argv[3] === '--extent';
  for (const variant of extentOnly ? ['extent'] : stockOnly ? ['stock'] : ['stock','eighth','depth','group','without_scene','restored'])
    runs.push(await check(variant));
  if (!stockOnly && !extentOnly) runs.push(await check('stock',true));
  await writeFile(join(evidence,'device.json'),JSON.stringify({chromium:browser.version(),runs},null,2)+'\n');
  console.log('Verified both installed compute stages and complete mappings on '+runs[0].adapter.description);
} finally { await browser.close(); }
