// Hardware qualification through the stock project picker or Open / Execute.
import assert from 'node:assert/strict';
import {mkdir, readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {chromium} from '../../../playground/node_modules/playwright/index.mjs';
import {expect} from '../../../playground/node_modules/@playwright/test/index.mjs';
import {savedProject} from '../../../playground/tests/browser/project-helpers.mjs';
import {importProject} from '../../../playground/src/project-archive.mjs';
import {outputText} from '../../../playground/tests/browser/output-text.mjs';
import {traceFrameResources} from '../../../playground/tests/browser/frame-readback-trace.mjs';
import {traceAdapter} from '../../../playground/tests/browser/pending-graphics-draw.mjs';

const [url, archive, out, profile] = process.argv.slice(2);
if (!out) throw Error('Usage: webgpu_check.mjs PLAYGROUND_URL --catalog|SOURCE.zip EVIDENCE_DIRECTORY');
const indexed = profile === '--indexed' || profile === '--edited-binding';
const packaged = profile === '--indexed';
if (profile && !indexed) throw Error('Unknown profile ' + profile);
const shaderPath = indexed ? 'words.tower' : 'transforms.tower';
const catalog = archive === '--catalog';
let group = 0, binding = 0;
if (indexed) {
  const project = await importProject(new Blob([await readFile(archive)]));
  const {stages} = JSON.parse(project.files.find(f => f.path === 'words.shader.json').text);
  ({group, binding} = stages[0].indexedStorage);
}
await mkdir(out, {recursive:true});
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--ignore-gpu-blocklist',
  '--enable-features=Vulkan','--disable-vulkan-surface','--use-angle=vulkan']});

// Observe the descriptors passed to the browser, the shader actually used and
// the terminal worker reply. All dispatch and submission still come from the guest.
function observeCompute() {
  const probe = {bindings:[], groups:[], dispatches:[], shaders:[], renders:0, submits:0};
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
  observe(GPUComputePassEncoder,'setBindGroup',(_,index) => probe.groups.push(index));
  observe(GPUComputePassEncoder,'dispatchWorkgroups',(_,x,y,z) => probe.dispatches.push([x,y,z]));
  observe(GPUCommandEncoder,'beginRenderPass',() => probe.renders++);
  observe(GPUQueue,'submit',() => probe.submits++);
  const send = self.postMessage.bind(self);
  self.postMessage = (data,...rest) => send(data.summary || data.error ? {...data,probe} : data,...rest);
}
try {
  const page = await browser.newPage();
  await page.context().grantPermissions(['clipboard-read', 'clipboard-write']);
  await page.context().route('**/graphics-worker.js', async route => {
    const response = await route.fetch();
    const observers = [observeCompute, traceFrameResources, traceAdapter];
    await route.fulfill({response,body:observers.map(fn => '(' + fn + ')();\n').join('') + await response.text()});
  });
  await page.addInitScript(() => {
    window.replies = [];
    window.Worker = class extends Worker {
      postMessage(data,...transfer) {
        this.stageSource = data.files?.find(file => ['transforms.tower','words.tower'].includes(file.path))?.text;
        super.postMessage(data,...transfer);
      }
      constructor(...args) {
        super(...args);
        this.addEventListener('message',({data}) => {
          if (data.probe) window.replies.push({source:this.stageSource,probe:data.probe,compiles:data.observedCompiles,events:data.frameEvents ?? [],summary:data.summary,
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
  await page.waitForFunction(name => document.querySelector('#project-kind option:checked').textContent === name,
    indexed ? 'Indexed word storage' : 'Guarded word transform');
  await page.locator('#build-targets summary').click();
  for (const id of ['interpreter','fast','wasm']) await page.locator('#target-' + id).uncheck();
  await page.locator('#build-targets summary').click();
  const selectShader = () => page.locator('#file-tree button[data-path="' + shaderPath + '"]').click();
  await selectShader();
  const original = await outputText(page,'editor');
  const expression = indexed ? 'input * 17' : 'x * 17';
  assert.ok(original.includes(expression));
  const cases = [['original',original],['edited',original.replace(expression,expression.replace('17','19'))],
    ['malformed',original.replace(expression,expression.replace('17',')'))],['restored',original]];
  if (indexed) cases.push(['reopened', original]);
  for (const [index,[name,source]] of cases.entries()) {
    if (name === 'reopened') {
      await page.reload();
      await selectShader();
      assert.equal(await outputText(page,'editor'), original);
      await page.locator('#auto-execute').uncheck();
      await page.locator('#build-targets summary').click();
      for (const id of ['interpreter','fast','wasm']) await page.locator('#target-' + id).uncheck();
      await page.locator('#build-targets summary').click();
    } else if (index) {
      await selectShader();
      await page.evaluate(text => navigator.clipboard.writeText(text),source);
      await page.locator('#editor .cm-content').focus();
      await page.keyboard.press('ControlOrMeta+a');
      await page.keyboard.press('ControlOrMeta+v');
      await expect.poll(() => outputText(page,'editor')).toBe(source);
      await expect.poll(async () => (await savedProject(page))?.files.find(file => file.path === shaderPath)?.text).toBe(source);
    }
    const reply = await page.evaluate(() => window.replies.length);
    const start = performance.now();
    await page.locator('#execute').click();
    await page.waitForFunction(n => window.replies.length > n,reply,{timeout:60000});
    const receipt = await page.evaluate(i => window.replies[i],reply);
    receipt.elapsedMs = performance.now()-start;
    await writeFile(join(out,name+'.json'),JSON.stringify(receipt,null,2));
    const {probe,events} = receipt;
    if (catalog || indexed) assert.equal(receipt.compiles, (catalog || packaged) && source === original ? 0 : 1, name + ' checked shader invocations');
    if (name === 'malformed') {
      assert.equal(probe.submits,0);
      assert.equal(receipt.file,shaderPath);
      assert.match(receipt.error,indexed ? /words\.tower:7:\d+/ : /transforms\.tower:4:\d+/);
      continue;
    }
    assert.equal(receipt.error,undefined);
    assert.equal(receipt.summary,'Compute submission complete');
    assert.equal(probe.adapter.isFallbackAdapter,false);
    assert.deepEqual(Buffer.from(probe.upload),await readFile(join(out,'input.bin')));
    assert.equal(probe.submits,1);
    assert.equal(probe.renders,0);
    assert.deepEqual(probe.groups,[group]);
    assert.deepEqual(probe.bindings,indexed ? [[binding,0,16]] : [[0,256,36]]);
    assert.deepEqual(probe.dispatches,indexed ? [[1,1,1]] : [[9,1,1]]);
    assert.equal(probe.shaders.length,1);
    const done = events.findIndex(e => e.op === 'queue done');
    const read = events.findIndex(e => e.op === 'read');
    const submitted = events.findIndex(e => e.op === 'submit');
    assert.ok(submitted >= 0 && done > submitted && read > done);
    const packet = Buffer.from(events[read].value);
    assert.equal(packet.length,indexed ? 28 : 304);
    await writeFile(join(out,name+'.wgsl'),probe.shaders[0]);
    await writeFile(join(out,name+'.webgpu'),packet);
    assert.deepEqual(packet,await readFile(join(out,indexed && ['restored','reopened'].includes(name) ? 'original.cpu' : name+'.cpu')));
  }
} finally { await browser.close(); }
