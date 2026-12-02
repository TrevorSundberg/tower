// Hardware qualification through the stock project picker or Open / Execute.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {mkdir, readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {chromium, devices} from '../../../playground/node_modules/playwright/index.mjs';
import {expect} from '../../../playground/node_modules/@playwright/test/index.mjs';
import {savedProject} from '../../../playground/tests/browser/project-helpers.mjs';
import {importProject} from '../../../playground/src/project-archive.mjs';
import {outputText} from '../../../playground/tests/browser/output-text.mjs';
import {traceFrameResources} from '../../../playground/tests/browser/frame-readback-trace.mjs';
import {traceAdapter} from '../../../playground/tests/browser/pending-graphics-draw.mjs';

import {verifyHeaderReadback, checkCompilerGeneration, checkHeaderStage} from './dispatch_header/editor_check.mjs';

const [url, archive, out, profile, stageName, device, ...extra] = process.argv.slice(2);
if (!out) throw Error('Usage: webgpu_check.mjs PLAYGROUND_URL --catalog|SOURCE.zip EVIDENCE_DIRECTORY');
const pinned = profile === '--pinned-compute-symbol';
const selected = pinned || profile === '--compute-symbol';
const historical = profile === '--dispatch-header';
const header = selected || historical;
if ((!historical && stageName) || (device && device !== '--pixel-7') || extra.length)
  throw Error('Expected --dispatch-header [matching|successor [--pixel-7]]');
const tile = profile === '--tile';
const indexed = header || profile === '--indexed' || profile === '--edited-binding';
const packaged = profile === '--indexed';
if (profile && !indexed && !tile) throw Error('Unknown profile ' + profile);
const shaderPath = tile ? 'tile/exchange.tower' : header ? 'controls.tower' : indexed ? 'words.tower' : 'transforms.tower';
const catalog = archive === '--catalog';
let group = 0, binding = 0, saved, headerStage;
if (indexed) {
  const bytes = await readFile(archive);
  if (historical) headerStage = await checkHeaderStage(url, bytes, stageName);
  const project = saved = await importProject(new Blob([bytes]));
  const stage = selected ? project.shaderPackage.request : JSON.parse(project.files.find(f => f.path === 'words.shader.json').text).stages[0];
  ({group, binding} = stage.indexedStorage);
}
await mkdir(out, {recursive:true});
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--ignore-gpu-blocklist',
  '--enable-features=Vulkan','--disable-vulkan-surface','--use-angle=vulkan']});

// Observe the descriptors passed to the browser, the shader actually used and
// the terminal worker reply. All dispatch and submission still come from the guest.
function observeCompute() {
  const probe = {bindings:[], groups:[], dispatches:[], shaders:[], renders:0, submits:0};
  probe.declarations = [];
  const instantiate = WebAssembly.instantiate;
  WebAssembly.instantiate = async function(...args) {
    const instance = await instantiate(...args);
    const emit = instance.exports?.tw_llvm_compute_symbol;
    if (!emit) return instance;
    const exports = {...instance.exports};
    exports.tw_llvm_compute_symbol = (text, length, environment, symbol, group, binding) => {
      const memory = new Uint8Array(exports.memory.buffer);
      const decoder = new TextDecoder();
      probe.declarations.push({entryPoint:'tw_llvm_compute_symbol', group, binding,
        selector:decoder.decode(memory.subarray(symbol,memory.indexOf(0,symbol))),
        source:decoder.decode(memory.subarray(text,text+length))});
      return emit(text, length, environment, symbol, group, binding);
    };
    return {exports};
  };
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
    if (uploads.has(buffer)) {
      probe.upload = Array.from(uploads.get(buffer));
      (probe.uploads ??= []).push(probe.upload);
    }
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
  observe(GPUCommandEncoder,'copyBufferToBuffer',(_,src,from,dst,to,size) => {
    (probe.copies ??= []).push([from,to,size]);
  });
  observe(GPUQueue,'submit',() => probe.submits++);
  const send = self.postMessage.bind(self);
  self.postMessage = (data,...rest) => send(data.summary || data.error ? {...data,probe} : data,...rest);
}
try {
  const page = await browser.newPage(device ? devices['Pixel 7'] : {});
  await page.context().grantPermissions(['clipboard-read', 'clipboard-write']);
  await page.context().route('**/graphics-worker.js', async route => {
    const response = await route.fetch();
    const observers = [observeCompute, traceFrameResources, traceAdapter];
    await route.fulfill({response,body:observers.map(fn => '(' + fn + ')();\n').join('') + await response.text()});
  });
  await page.addInitScript(shaderPath => {
    window.replies = [];
    window.Worker = class extends Worker {
      postMessage(data,...transfer) {
        this.stageSource = data.files?.find(file => file.path === shaderPath)?.text;
        super.postMessage(data,...transfer);
      }
      constructor(...args) {
        super(...args);
        this.addEventListener('message',({data}) => {
          if (data.modules && data.hashes) window.compilerHashes = data.hashes;
          if (data.probe) window.replies.push({source:this.stageSource,probe:data.probe,compiles:data.observedCompiles,events:data.frameEvents ?? [],summary:data.summary,
            error:data.error,file:data.errorFile,offset:data.errorOffset});
        });
      }
    };
  }, shaderPath);
  await page.goto(url);
  await page.waitForFunction(() => document.querySelector('#status').textContent.includes('Complete'));
  if (historical) {
    const client = await page.evaluate(() => ({
      userAgent:navigator.userAgent, touchPoints:navigator.maxTouchPoints, pixelRatio:devicePixelRatio,
    }));
    await writeFile(join(out,'stage.json'), JSON.stringify({
      stage:stageName ?? 'matching', ...headerStage, browser:browser.version(),
      profile:device ? 'Pixel 7' : 'desktop', viewport:page.viewportSize(), ...client,
    }, null, 2));
  }
  await page.locator('#auto-execute').uncheck();
  if (catalog) await page.locator('#project-kind').selectOption(tile ? 'example:gpu_workgroup_tile' : 'example:gpu_compute');
  else await page.locator('#file').setInputFiles(archive);
  await page.waitForFunction(name => document.querySelector('#project-kind option:checked').textContent === name,
    saved?.name ?? (tile ? '8×8 workgroup tile' : 'Guarded word transform'));
  await page.locator('#build-targets summary').click();
  for (const id of ['interpreter','fast','wasm']) await page.locator('#target-' + id).uncheck();
  await page.locator('#build-targets summary').click();
  const selectShader = () => page.locator('#file-tree button[data-path="' + shaderPath + '"]').click();
  await selectShader();
  const original = await outputText(page,'editor');
  if (header) assert.equal(original, saved.files.find(file => file.path === shaderPath).text);
  const expression = tile ? 'lane ^ 32' : header ? 'count / 7' : indexed ? 'input * 17' : 'x * 17';
  assert.ok(original.includes(expression));
  const edited = original.replace(expression, tile ? 'lane ^ 1' : header ? 'count / 9' : expression.replace('17','19'));
  const invalid = original.replace(expression, header ? ')' : expression.replace('17',')'));
  let accepted;
  const cases = [['original',original], ['edited',edited], ['malformed',invalid]];
  if (header) cases.push(['runtime-divisor',original.replace(expression, 'count / words[4]')]);
  cases.push(['restored',header ? edited : original]);
  if (indexed) cases.push(['reopened', header ? edited : original]);
  if (selected) cases.push(['saved-zip',edited]);
  else if (header) cases.push(['stock-again',original]);
  if (tile) {
    const divergent = original.replace('tower_workgroup_barrier_v1(tile);', 'if lane < 32 { tower_workgroup_barrier_v1(tile); }');
    assert.notEqual(divergent, original);
    cases.splice(0, cases.length, ['packaged',original], ['original',original + '\n// source replay'],
      ['edited',edited], ['divergent',divergent], ['recovered',edited], ['restored',original],
      ['generation-original',original], ['generation-edited',edited], ['generation-divergent',divergent],
      ['generation-recovered',edited], ['generation-restored',original]);
  }
  const stockPackage = tile && (await savedProject(page)).shaderPackage;
  for (const [index,[name,source]] of cases.entries()) {
    if (name === 'saved-zip') {
      const waiting = page.waitForEvent('download');
      await page.locator('#save').click();
      const zip = join(out,'edited.zip');
      await (await waiting).saveAs(zip);
      const exported = await importProject(new Blob([await readFile(zip)]));
      assert.ok(exported.files.every(f => f.path.endsWith('.tower')));
      assert.equal(exported.checkedShader,undefined);
      assert.deepEqual(exported.shaderPackage.payload,accepted);
      const previous = await page.locator('#project-kind').inputValue();
      await page.locator('#file').setInputFiles(zip);
      await expect(page.locator('#project-kind')).not.toHaveValue(previous);
      await selectShader();
      assert.equal(await outputText(page,'editor'),source);
    } else if (name === 'reopened') {
      await page.reload();
      await selectShader();
      assert.equal(await outputText(page,'editor'), source);
      await page.locator('#auto-execute').uncheck();
      await page.locator('#build-targets summary').click();
      for (const id of ['interpreter','fast','wasm']) await page.locator('#target-' + id).uncheck();
      await page.locator('#build-targets summary').click();
    } else if (index) {
      if (historical && name === 'malformed') await checkCompilerGeneration(page, out, headerStage.llvm);
      if (name === 'generation-original') await checkCompilerGeneration(page, out, stockPackage.compilerSha256);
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
    receipt.generation = await page.locator('#active-compiler').textContent();
    await writeFile(join(out,name+'.json'),JSON.stringify(receipt,null,2));
    const {probe,events} = receipt;
    if (tile) {
      assert.equal(receipt.source,source);
      assert.deepEqual((await savedProject(page)).shaderPackage,stockPackage);
      assert.equal(receipt.compiles, ['packaged','restored'].includes(name) ? 0 : 1);
      if (name.endsWith('divergent')) {
        assert.equal(receipt.file,shaderPath);
        assert.match(receipt.error,/workgroup tile requires straight-line control flow/);
        assert.equal(probe.submits,0);
        assert.deepEqual(probe.shaders,[]);
        continue;
      }
    } else if (header) {
      assert.equal(receipt.source, source);
      if (selected) {
        if (receipt.error && !['malformed','runtime-divisor'].includes(name)) throw Error(receipt.error);
        const refused = name === 'runtime-divisor' || name === 'malformed';
        const cached = name === 'restored' || name === 'reopened';
        assert.equal(receipt.compiles, cached || (pinned && name === 'original') ? 0 : 1, name + ' bound shader invocations');
        const {request} = saved.shaderPackage;
        assert.deepEqual(probe.declarations, Array(receipt.compiles).fill({
          entryPoint:'tw_llvm_compute_symbol', selector:request.symbol, group, binding,
          source:saved.files.find(file => file.path === request.source).text,
        }));
        const record = (await savedProject(page)).shaderPackage;
        assert.deepEqual(record.request, saved.shaderPackage.request);
        if (refused || cached) assert.deepEqual(record.payload, accepted);
        else {
          await expect.poll(async () => (await savedProject(page)).shaderPackage.payload.sha256)
            .toBe(createHash('sha256').update(probe.shaders[0]).digest('hex'));
          accepted = (await savedProject(page)).shaderPackage.payload;
        }
        await writeFile(join(out,name+'-package.json'),JSON.stringify((await savedProject(page)).shaderPackage));
      } else {
        const rebuilt = ['malformed','runtime-divisor','restored'].includes(name);
        assert.equal(receipt.generation, rebuilt ? 'Compiler generation 1' : 'Original compiler');
        assert.deepEqual((await savedProject(page)).shaderPackage, saved.shaderPackage);
        assert.equal(receipt.compiles, source === original ? headerStage.stockCompiles : 2, name + ' checked shader invocations');
      }
      if (name === 'runtime-divisor' || name === 'malformed') {
        assert.equal(receipt.file, shaderPath);
        assert.match(receipt.error, name === 'runtime-divisor' ? /nonzero u32 literal divisor/ : /controls\.tower:\d+:\d+/);
        assert.equal(probe.submits, 0);
        assert.equal(probe.dispatches.length, 0);
        assert.equal(probe.shaders.length, 0);
        assert.equal(events.some(e => e.op === 'read'), false);
        continue;
      }
    } else if (catalog || indexed) assert.equal(receipt.compiles, (catalog && name === 'original') || (packaged && source === original) ? 0 : 1, name + ' checked shader invocations');
    if (name === 'malformed') {
      assert.equal(probe.submits,0);
      assert.equal(receipt.file,shaderPath);
      assert.match(receipt.error,indexed ? /words\.tower:7:\d+/ : /transforms\.tower:4:\d+/);
      continue;
    }
    assert.equal(receipt.error,undefined);
    assert.equal(receipt.summary,'Compute submission complete');
    assert.equal(probe.adapter.isFallbackAdapter,false);
    if (!header) assert.deepEqual(Buffer.from(probe.upload),await readFile(join(out,'input.bin')));
    assert.equal(probe.submits,1);
    assert.equal(probe.renders,0);
    if (header) {
      await verifyHeaderReadback({out, name, stock:source === original, saved, probe, events, group, binding});
      continue;
    }
    assert.deepEqual(probe.groups,[group]);
    assert.deepEqual(probe.bindings,indexed ? [[binding,0,16]] : [[0,256,tile ? 1536 : 36]]);
    assert.deepEqual(probe.dispatches,indexed ? [[1,1,1]] : (tile ? [[3,2,1]] : [[9,1,1]]));
    assert.equal(probe.shaders.length,1);
    const done = events.findIndex(e => e.op === 'queue done');
    const read = events.findIndex(e => e.op === 'read');
    const submitted = events.findIndex(e => e.op === 'submit');
    assert.ok(submitted >= 0 && done > submitted && read > done);
    const packet = Buffer.from(events[read].value);
    assert.equal(packet.length,tile ? 1804 : indexed ? 28 : 304);
    await writeFile(join(out,name+'.wgsl'),probe.shaders[0]);
    await writeFile(join(out,name+'.webgpu'),packet);
    if (tile) {
      const expected = await readFile(join(out, source === edited ? 'edited.cpu' : 'original.cpu'));
      assert.deepEqual(packet,expected);
      assert.deepEqual(probe.copies,[[0,0,packet.length]]);
      if (source !== edited) assert.equal(probe.shaders[0],stockPackage.modules[0].wgsl);
      else assert.notEqual(probe.shaders[0],stockPackage.modules[0].wgsl);
      continue;
    }
    assert.deepEqual(packet,await readFile(join(out,indexed && ['restored','reopened'].includes(name) ? 'original.cpu' : name+'.cpu')));
  }
} finally { await browser.close(); }
