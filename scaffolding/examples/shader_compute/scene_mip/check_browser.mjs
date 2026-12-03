import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFile, mkdir, writeFile} from 'node:fs/promises';
import {join, resolve} from 'node:path';
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';

const out = resolve(process.argv[2]);
const cpu = join(out,'planes/accepted/cpu/ordinary');
const here = path => new URL(path,import.meta.url).pathname;
const files = {
  'device.mjs':here('device.mjs'), 'scene_mip.mjs':here('webgpu.mjs'),
  'scene_planes.mjs':here('../temporal_halo/scene_planes/webgpu.mjs'), 'array_mip.mjs':here('../array_mip/webgpu.mjs'),
  ...Object.fromEntries(['graphics-imports.mjs','host-bytes.mjs'].map(k => [k,here('../../../../playground/src/'+k)])),
  'scene.wasm':join(out,'scene/scene.wasm'), 'mip.wasm':join(out,'stock.wasm'), 'eighth.wasm':join(out,'eighth.wasm'),
  'initial.bin':join(cpu,'initial.bin'), 'upload.bin':join(out,'upload.bin'),
};
const digest = data => createHash('sha256').update(data).digest('hex');
const browser = await chromium.launch({executablePath:process.env.CHROMIUM,args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--use-angle=vulkan',
  '--enable-features=Vulkan','--disable-vulkan-surface','--ignore-gpu-blocklist',
]});
const evidence = join(out,'physical');
try {
  await mkdir(evidence);
  const page = await browser.newPage();
  const requests = [];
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
  const {adapter,shaders} = await page.evaluate(async () => (await import('./device.mjs')).setup());
  const modules = [];
  for (const [i,text] of shaders.entries()) {
    const ref = i % 2 === 0 ? 'planes/guest/ordinary' : 'reduction/editable/'+(i === 5 ? 'eighth' : 'stock');
    const data = Buffer.from(text);
    assert.deepEqual(data,await readFile(join(out,ref,'submitted.wgsl')));
    modules.push({bytes:data.length,sha256:digest(data)});
  }
  assert.equal(modules.length,6);
  assert.deepEqual(new Set(requests),new Set(['/',...Object.keys(files).map(k => '/'+k)]));
  const texture = 0;
  const sceneBindings = [100,164,1].map((binding,i) => ({binding,view:{texture,dimension:'2d',
    baseMipLevel:0,mipLevelCount:1,baseArrayLayer:[1,3,2][i],arrayLayerCount:1}}));
  const mipBindings = [740,21].map((binding,i) => ({binding,view:{texture,dimension:'2d-array',
    baseMipLevel:i,mipLevelCount:1,baseArrayLayer:0,arrayLayerCount:5}}));
  const receipts = [], samples = [];
  async function run(name, discard = false, sample) {
    const {bytes,events,construction,...times} = await page.evaluate(([n,d]) => window.replay(n,d),[name,discard]);
    const omitted = name === 'omitted';
    if (sample === undefined) {
      const encoder = events[2].encoder;
      assert.ok(Number.isInteger(encoder));
      const copyEncoder = events.at(-2).encoder;
      assert.equal(copyEncoder !== encoder,discard);
      const shader = name === 'quarter' ? 2 : name === 'eighth' ? 4 : 0;
      const pass = (shader,index,bindings,grid) => [
        {op:'begin',encoder},{op:'dispatch',encoder,shader,index,bindings,grid},{op:'end',encoder},
      ];
      assert.deepEqual(events,[
        ...[0,1].map(level => ({op:'upload',level,texture})),
        ...(omitted ? [] : pass(shader,1,sceneBindings,[2,2,1])),
        ...pass(shader+1,0,mipBindings,[1,1,5]),
        ...[0,1].map(level => ({op:'copy',level,texture,encoder:copyEncoder})),
        {op:'submit',encoders:[copyEncoder]},
      ]);
    }
    const refs = [join(cpu,omitted || discard ? 'initial.bin' : 'expected.bin'),
      join(out,(discard ? 'upload' : omitted ? 'omitted' : name === 'eighth' ? 'eighth' : 'quarter')+'.bin')];
    const buffers = [];
    for (const [level,[w,h]] of [[13,11],[6,5]].entries()) {
      const ref = await readFile(refs[level]);
      assert.equal(ref.length,w*h*5*16);
      const want = Buffer.alloc(256+256*h*5+32,0xa5);
      for (let row=0; row<h*5; row++)
        ref.copy(want,256+row*256,row*w*16,(row+1)*w*16);
      const actual = Buffer.from(bytes[level]);
      assert.deepEqual(actual,want,name+' level '+level);
      if (sample === undefined) {
        const file = (discard ? 'discard' : name)+'-'+level+'.mapped';
        await writeFile(join(evidence,file),actual);
        buffers.push({file,mappedBytes:actual.length,texelBytes:ref.length,texelSha256:digest(ref),sha256:digest(actual)});
      }
    }
    if (sample === undefined) receipts.push({name,discard,events,construction,buffers});
    else samples.push({name,sample,...times});
  }
  for (const name of ['direct','quarter','eighth','omitted']) await run(name);
  await run('quarter',true);
  const [quarter,eighth,omitted] = await Promise.all(['quarter','eighth','omitted'].map(k => readFile(join(out,k+'.bin'))));
  const stride = 6*5*16;
  const target = b => b.subarray(2*stride,3*stride);
  assert.notDeepEqual(target(quarter),target(eighth));
  assert.notDeepEqual(target(quarter),target(omitted));
  await page.evaluate(() => window.stopTrace());
  for (let sample=0; sample<=12; sample++) {
    for (const name of sample%2 ? ['quarter','direct'] : ['direct','quarter']) await run(name,false,sample);
  }
  await page.evaluate(() => window.closeFixture());
  const report = {chromium:browser.version(),adapter,modules,requests,receipts,samples,completed:true,validationErrors:0};
  await writeFile(join(evidence,'device.json'),JSON.stringify(report,null,2)+'\n');
  console.log('Verified both texture levels, guard layers and copy padding on '+adapter.description);
} finally { await browser.close(); }
