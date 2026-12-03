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
  const install = join(out,'install',variant);
  const inventory = [...hostFiles,'scene_mip.wasm'];
  assert.deepEqual((await readdir(install)).sort(),inventory.sort());
  const files = Object.fromEntries(inventory.map(name => [name,join(install,name)]));
  Object.assign(files,{
    'device.mjs':here('device.mjs'), 'initial.bin':join(pin,'initial.bin'), 'upload.bin':join(pin,'upload.bin'),
  });
  if (compare) {
    files['scene.wasm'] = join(out,'legacy/scene/scene.wasm');
    files['mip.wasm'] = join(out,'legacy/mip/mip.wasm');
    for (const name of hostFiles) files['baseline/'+name] = join(out,'baseline',name);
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
  const adapter = await page.evaluate(async compare => (await import('./device.mjs')).setup(compare),compare);
  let moduleIndex = 0;
  async function open(legacy, observed) {
    const start = requests.length;
    const {openMs,shaders} = await page.evaluate(old => window.openFixture(old),legacy);
    const fetched = requests.slice(start);
    assert.deepEqual(fetched,legacy ? ['/scene.wasm','/mip.wasm'] : ['/scene_mip.wasm']);
    if (observed) {
      const expected = [variant === 'depth' ? join(out,'depth.wgsl') : join(pin,'scene.wgsl'),
        join(pin,variant === 'eighth' ? 'eighth.wgsl' : 'stock.wgsl')];
      const modules = [];
      assert.equal(shaders.length,moduleIndex+2);
      for (const [i,file] of expected.entries()) {
        const data = Buffer.from(shaders[moduleIndex+i]);
        assert.deepEqual(data,await readFile(file));
        await writeFile(join(evidence,label+'-'+(legacy?'two':'one')+'-'+i+'.wgsl'),data);
        modules.push({bytes:data.length,sha256:digest(data)});
      }
      opens.push({legacy,openMs,fetched,modules});
    }
    return openMs;
  }

  async function replay(control, legacy, traced) {
    const omitted = control === 'omitted', discard = control === 'discard';
    const name = omitted ? 'omitted' : variant === 'eighth' ? 'eighth' : 'quarter';
    const expected = frozen.receipts.find(r => r.name===name && r.discard===discard);
    const {bytes,events,construction,...times} = await page.evaluate(
      ([omit,drop]) => window.replay(omit,drop),[omitted,discard]);
    if (traced) {
      const trace = structuredClone(expected.events);
      const oldEncoder = trace[2].encoder;
      const encoder = events[2].encoder;
      assert.ok(Number.isInteger(encoder));
      // Compare identities relative to the encoder and the two newly observed modules.
      for (const event of trace) {
        if ('encoder' in event) event.encoder += encoder-oldEncoder;
        if (event.encoders) event.encoders = event.encoders.map(id => id+encoder-oldEncoder);
        if (event.op === 'dispatch') {
          event.shader = moduleIndex+(event.index===0 ? 1 : 0);
          if (variant==='depth' && event.index===1) event.bindings[1].binding = 173;
        }
      }
      assert.deepEqual(events,trace);
    }
    const buffers = [];
    for (const [i,ref] of expected.buffers.entries()) {
      const data = Buffer.from(bytes[i]);
      assert.deepEqual(data,await readFile(join(reference,ref.file)),variant+' '+control+' level '+i);
      if (traced) {
        const file = [label,legacy?'two':'one',control,i].join('-')+'.mapped';
        await writeFile(join(evidence,file),data);
        buffers.push({file,bytes:data.length,sha256:digest(data),texelSha256:ref.texelSha256});
      }
    }
    if (traced) receipts.push({legacy,control,events,construction,buffers});
    return times;
  }
  await open(false,true);
  await replay('composed',false,true);
  if (!compare && variant==='stock') {
    await replay('omitted',false,true);
    await replay('discard',false,true);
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
        samples.push({sample,legacy,openMs,...times});
      }
    }
  }
  await page.evaluate(() => window.closeFixture());
  assert.deepEqual(new Set(requests),new Set(['/',...Object.keys(files).map(k => '/'+k)]));
  const wasmBytes = {};
  for (const [url,path] of Object.entries(files)) if (url.endsWith('.wasm')) wasmBytes[url] = (await stat(path)).size;
  await page.close();
  return {variant,compare,adapter,wasmBytes,opens,receipts,requests,samples,completed:true,validationErrors:0};
}

try {
  const runs = [];
  for (const variant of ['stock','eighth','depth','restored']) runs.push(await check(variant));
  runs.push(await check('stock',true));
  await writeFile(join(evidence,'device.json'),JSON.stringify({chromium:browser.version(),runs},null,2)+'\n');
  console.log('Verified both installed compute stages and complete mappings on '+runs[0].adapter.description);
} finally { await browser.close(); }
