// Hardware qualification through the stock project picker or Open / Execute.
import assert from 'node:assert/strict';
import {mkdir, readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {chromium} from '../../../playground/node_modules/playwright/index.mjs';
import {outputText} from '../../../playground/tests/browser/output-text.mjs';
import {traceFrameResources} from '../../../playground/tests/browser/frame-readback-trace.mjs';
import {traceAdapter} from '../../../playground/tests/browser/pending-graphics-draw.mjs';

const [url, archive, out] = process.argv.slice(2);
if (!out) throw Error('Usage: webgpu_check.mjs PLAYGROUND_URL --catalog|SOURCE.zip EVIDENCE_DIRECTORY');
const catalog = archive === '--catalog';
await mkdir(out, {recursive:true});
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--ignore-gpu-blocklist',
  '--enable-features=Vulkan','--disable-vulkan-surface','--use-angle=vulkan']});

// Observe the descriptors passed to the browser, the shader actually used and
// the terminal worker reply. All dispatch and submission still come from the guest.
function observeCompute() {
  const probe = {bindings:[], dispatches:[], shaders:[], renders:0, submits:0};
  function observe(type, name, call) {
    const original = type.prototype[name];
    type.prototype[name] = function(...args) {
      call(this,...args);
      return original.apply(this,args);
    };
  }
  const uploads = new WeakMap();
  const mappedRange = GPUBuffer.prototype.getMappedRange;
  GPUBuffer.prototype.getMappedRange = function(...args) {
    const range = mappedRange.apply(this,args);
    if (this.usage & GPUBufferUsage.STORAGE) uploads.set(this,new Uint8Array(range));
    return range;
  };
  observe(GPUBuffer,'unmap',buffer => {
    if (uploads.has(buffer)) probe.upload = Array.from(uploads.get(buffer));
  });
  observe(GPUDevice,'createBindGroup',(device,d) => {
    const info = device.adapterInfo;
    probe.adapter = Object.fromEntries(['vendor','description','device','backend','driver','isFallbackAdapter'].map(k => [k,info[k]]));
    for (const {binding,resource} of d.entries) probe.bindings.push([binding,resource.offset,resource.size]);
  });
  observe(GPUDevice,'createShaderModule',(_,d) => probe.shaders.push(d.code));
  observe(GPUComputePassEncoder,'dispatchWorkgroups',(_,x,y,z) => probe.dispatches.push([x,y,z]));
  observe(GPUCommandEncoder,'beginRenderPass',() => probe.renders++);
  observe(GPUQueue,'submit',() => probe.submits++);
  const send = self.postMessage.bind(self);
  self.postMessage = (data,...rest) => send(data.summary || data.error ? {...data,probe} : data,...rest);
}
try {
  const page = await browser.newPage();
  await page.context().route('**/graphics-worker.js', async route => {
    const response = await route.fetch();
    const observers = [observeCompute, traceFrameResources, traceAdapter];
    await route.fulfill({response,body:observers.map(fn => '(' + fn + ')();\n').join('') + await response.text()});
  });
  await page.addInitScript(() => {
    window.replies = [];
    window.Worker = class extends Worker {
      constructor(...args) {
        super(...args);
        this.addEventListener('message',({data}) => {
          if (data.probe) window.replies.push({probe:data.probe,compiles:data.observedCompiles,events:data.frameEvents ?? [],summary:data.summary,
            error:data.error,file:data.errorFile,offset:data.errorOffset});
        });
      }
    };
  });
  await page.goto(url);
  await page.waitForFunction(() => document.querySelector('#status').textContent.includes('Complete'));
  await page.locator('#auto-execute').uncheck();
  if (catalog) await page.locator('#project-kind').selectOption('example:gpu_compute');
  else await page.locator('#file').setInputFiles(archive);
  await page.waitForFunction(() => document.querySelector('#project-kind option:checked').textContent === 'Guarded word transform');
  await page.locator('#build-targets summary').click();
  for (const id of ['interpreter','fast','wasm']) await page.locator('#target-' + id).uncheck();
  await page.locator('#build-targets summary').click();
  await page.locator('#file-tree button[data-path="transforms.tower"]').click();
  const original = await outputText(page,'editor');
  assert.ok(original.includes('x * 17'));
  const cases = [['original',original],['edited',original.replace('x * 17','x * 19')],
    ['malformed',original.replace('x * 17','x * )')],['restored',original]];
  for (const [index,[name,source]] of cases.entries()) {
    if (index) {
      await page.locator('#editor .cm-content').click();
      await page.keyboard.press('ControlOrMeta+a');
      await page.keyboard.insertText(source);
    }
    const start = performance.now();
    await page.locator('#execute').click();
    await page.waitForFunction(n => window.replies.length > n,index,{timeout:60000});
    const receipt = await page.evaluate(i => window.replies[i],index);
    receipt.elapsedMs = performance.now()-start;
    await writeFile(join(out,name+'.json'),JSON.stringify(receipt,null,2));
    const {probe,events} = receipt;
    if (catalog) assert.equal(receipt.compiles, source === original ? 0 : 1, name + ' checked shader invocations');
    if (name === 'malformed') {
      assert.equal(probe.submits,0);
      assert.equal(receipt.file,'transforms.tower');
      assert.match(receipt.error,/transforms\.tower:4:\d+/);
      continue;
    }
    assert.equal(receipt.error,undefined);
    assert.equal(receipt.summary,'Compute submission complete');
    assert.equal(probe.adapter.isFallbackAdapter,false);
    assert.deepEqual(Buffer.from(probe.upload),await readFile(join(out,'input.bin')));
    assert.equal(probe.submits,1);
    assert.equal(probe.renders,0);
    assert.deepEqual(probe.bindings,[[0,256,36]]);
    assert.deepEqual(probe.dispatches,[[9,1,1]]);
    assert.equal(probe.shaders.length,1);
    const done = events.findIndex(e => e.op === 'queue done');
    const read = events.findIndex(e => e.op === 'read');
    const submitted = events.findIndex(e => e.op === 'submit');
    assert.ok(submitted >= 0 && done > submitted && read > done);
    const packet = Buffer.from(events[read].value);
    assert.equal(packet.length,304);
    await writeFile(join(out,name+'.wgsl'),probe.shaders[0]);
    await writeFile(join(out,name+'.webgpu'),packet);
    assert.deepEqual(packet,await readFile(join(out,name+'.cpu')));
  }
} finally { await browser.close(); }
