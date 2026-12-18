// Ordinary editor replay. Only the worker-side WebIDL observer injects faults.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {mkdir,readFile,writeFile} from 'node:fs/promises';
import {test,expect} from './failure-diagnostics.mjs';
import {exportProject, importProject} from '../../src/project-archive.mjs';
import {outputText} from './output-text.mjs';

// The release suite opens the ZIP emitted by packageShaders on this server.
if (process.platform === 'linux') {
  test.use({launchOptions:async ({launchOptions},use) => {
    await use({...launchOptions,args:[...new Set([...(launchOptions.args ?? []),
      '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--ignore-gpu-blocklist',
      '--use-angle=vulkan','--enable-features=Vulkan','--disable-vulkan-surface'])]});
  }});
}
const hash = data => createHash('sha256').update(data).digest('hex');

function observeCompute() {
  const worker = crypto.randomUUID(), ids = new WeakMap(), log = [];
  let sequence = 0, fault, release;
  const id = object => {
    if (!ids.has(object)) ids.set(object,++sequence);
    return ids.get(object);
  };
  const record = (op,fields={}) => log.push({op,...fields,time:performance.now()});
  const send = self.postMessage.bind(self);
  const emit = (label,data={}) => send({computeObservation:{worker,label,log:log.splice(0),...data}});
  self.addEventListener('message',({data}) => {
    if (data.sourceRevision !== undefined) { fault = data.testFault; record('execute',{id:data.id,temporal:!!data.scriptProgram}); }
    if (data.command === 'cancel' || data.command === 'closeCompute') { record(data.command); release?.(); }
  });
  const instantiate = WebAssembly.instantiate.bind(WebAssembly);
  WebAssembly.instantiate = async (...args) => {
    const instance = await instantiate(...args), e = instance.exports;
    if (!e?.dispatch_compute && !e?.tw_llvm_compute_symbol) return instance;
    const exports = {...e};
    const names = e.dispatch_compute ? ['tower_main','dispatch_compute','discard_compute','close_compute'] : ['tw_llvm_compile_options','tw_llvm_wgsl_indexed','tw_llvm_compute_symbol'];
    for (const name of names) exports[name] = (...args) => {
      if (name === 'tw_llvm_wgsl_indexed') {
        const [source,length,environment,ptr] = args, binding = args[6], group = args[11];
        const memory = new Uint8Array(e.memory.buffer);
        record(name,{instance:id(instance),environment,group,binding,
          source:new TextDecoder().decode(memory.subarray(source,source+length)),
          symbol:new TextDecoder().decode(memory.subarray(ptr,memory.indexOf(0,ptr)))});
      } else record(name,{instance:id(instance)});
      return e[name](...args);
    };
    return {exports};
  };
  function wrap(type,name,fn) {
    const method = type.prototype[name];
    type.prototype[name] = function(...args) { return fn(this,method.bind(this),args); };
  }
  wrap(GPUAdapter,'requestDevice',async (adapter,call,args) => {
    const device = await call(...args);
    const info = Object.fromEntries(['vendor','architecture','description','device','backend','driver','isFallbackAdapter']
      .map(key=>[key,adapter.info[key]]));
    record('device',{id:id(device),queue:id(device.queue),info,features:[...device.features],maxBindGroups:device.limits.maxBindGroups});
    return device;
  });
  let scopes = [];
  wrap(GPUDevice,'pushErrorScope',(device,call,[filter]) => {
    call(filter); scopes.push(filter); record('push',{device:id(device),filter,depth:scopes.length});
  });
  wrap(GPUDevice,'popErrorScope',async (device,call) => {
    const filter = scopes.pop(), depth = scopes.length;
    const error = await call();
    record('pop',{device:id(device),filter,depth,error:error?.message});
    return error;
  });
  wrap(GPUDevice,'createShaderModule',(device,call,[descriptor]) => {
    const module = call(fault === 'invalid' ? {...descriptor,code:'invalid_wgsl'} : descriptor);
    record('module',{device:id(device),module:id(module),fault,code:descriptor.code});
    return module;
  });
  wrap(GPUDevice,'createComputePipelineAsync',async (device,call,[descriptor]) => {
    const pipeline = await call(descriptor);
    record('pipeline',{device:id(device),pipeline:id(pipeline),module:id(descriptor.compute.module)});
    if (fault === 'hold') await new Promise(resolve => { release = resolve; emit('held'); });
    return pipeline;
  });
  wrap(GPUComputePassEncoder,'setPipeline',(_,call,[p]) => { record('bind',{pipeline:id(p)}); return call(p); });
  wrap(GPUQueue,'submit',(queue,call,args) => { call(...args); record('submit',{queue:id(queue)}); });
  wrap(GPUQueue,'onSubmittedWorkDone',async (queue,call) => { await call(); record('done',{queue:id(queue)}); });
  wrap(GPUBuffer,'getMappedRange',(buffer,call,args) => {
    const mapped = call(...args);
    if (buffer.usage & GPUBufferUsage.MAP_READ) record('mapped',{bytes:Array.from(new Uint8Array(mapped))});
    return mapped;
  });
  wrap(GPUDevice,'destroy',(device,call) => { record('destroy',{device:id(device),depth:scopes.length}); return call(); });
  self.postMessage = (data,...args) => {
    if (data.result || data.closedCompute || data.error)
      emit(data.closedCompute ? 'closed' : 'result',{id:data.id,accepted:data.accepted,error:data.error ?? data.result?.error,
        file:data.result?.errorFile,offset:data.result?.errorOffset});
    return send(data,...args);
  };
}

test('ordinary Execute replaces an editable compute import on its live Wasm device', async ({page},info) => {
  test.setTimeout(120000);
  const out = info.outputPath('compute');
  await mkdir(out,{recursive:true});
  await page.context().route('**/execution-worker.js',async route => {
    const response = await route.fetch({maxRetries:1});
    await route.fulfill({response,body:'('+observeCompute+')();\n'+await response.text()});
  });
  await page.addInitScript(() => {
    localStorage.setItem('tower-auto-execute-v1','false');
    window.observations = [];
    window.Worker = class extends Worker {
      constructor(...args) {
        super(...args);
        this.addEventListener('message',({data}) => { if (data.computeObservation) window.observations.push(data.computeObservation); });
      }
      postMessage(data,...args) {
        if (data.sourceRevision !== undefined) { data.testFault = window.computeFault; window.computeFault = undefined; }
        super.postMessage(data,...args);
      }
    };
  });
  await page.goto('/playground/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#build-targets summary').click();
  for (const box of await page.locator('#target-options input').all())
    await box.setChecked(await box.getAttribute('id') === 'target-wasm');
  await page.locator('#record-script').uncheck();
  await page.locator('#build-targets summary').click();
  const project = 'example:editable_compute';
  await page.locator('#project-kind').selectOption(project);
  await page.locator('#file-tree button[data-path="controls.tower"]').click();
  async function open(zip) {
    const old = await page.locator('#project-kind').inputValue();
    const chooser = page.waitForEvent('filechooser');
    await page.locator('#open').click();
    await (await chooser).setFiles(zip);
    await expect(page.locator('#project-kind')).not.toHaveValue(old);
  }
  const published = await page.request.get('/editable-compute.zip');
  assert.equal(published.status(),200);
  assert.equal((await importProject(new Blob([await published.body()]))).files[0].path,'live/app.tower');
  let producer = 'branch_effect';
  const original = await outputText(page,'editor');
  const divide = by => original.replace('count / 7','count / '+by);
  assert.notEqual(divide(9),original);
  async function edit(text) {
    await page.locator('#editor .cm-content').focus();
    await page.keyboard.press('ControlOrMeta+a');
    await page.keyboard.insertText(text);
    assert.equal(await outputText(page,'editor'),text);
  }
  const click = () => page.locator('#execute').click();
  async function fault(mode) { await page.evaluate(mode=>{ window.computeFault = mode; },mode); }
  async function reply(name,label='result') {
    try { await page.waitForFunction(label => window.observations.some(r=>r.label === label),label); }
    catch (error) {
      console.error(await page.locator('#project-output,#execution-status,#llvm-error,#diagnostic,#target-wasm').allTextContents());
      throw error;
    }
    const r = await page.evaluate(label=>window.observations.splice(window.observations.findIndex(r=>r.label===label),1)[0],label);
    if (label === 'result') await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','false');
    r.panel = await page.locator('#project-output').textContent();
    r.editorSha256 = hash(await outputText(page,'editor'));
    await writeFile(out+'/'+name+'.json',JSON.stringify(r)+'\n');
    console.log(name,r.worker,r.accepted,r.error ?? r.panel);
    return r;
  }
  const ops = (r,op) => r.log.filter(e=>e.op===op);
  let worker, application, compiler, environment, device, queue, pipeline;
  async function run(name,oracle,compiled=true) {
    await click();
    const r = await reply(name);
    assert.ok(!r.error,r.error);
    assert.equal(ops(r,'execute')[0].temporal,false);
    assert.equal(ops(r,'tw_llvm_compile_options').length,worker ? 0 : 1);
    assert.equal(ops(r,'tw_llvm_compute_symbol').length,0);
    if (!worker) {
      worker = r.worker;
      application = ops(r,'tower_main')[0].instance;
      compiler = ops(r,'tw_llvm_wgsl_indexed')[0].instance;
      environment = ops(r,'tw_llvm_wgsl_indexed')[0].environment;
      const opened = ops(r,'device')[0];
      assert.equal(opened.info.isFallbackAdapter,false);
      assert.ok(opened.info.driver && opened.info.device);
      device = opened.id; queue = opened.queue;
    } else {
      assert.equal(r.worker,worker);
      assert.equal(ops(r,'tower_main').length+ops(r,'device').length,0);
    }
    assert.deepEqual(ops(r,'dispatch_compute').map(e=>e.instance),[application]);
    assert.equal(ops(r,'tw_llvm_wgsl_indexed').length,Number(compiled));
    if (compiled) {
      const [call] = ops(r,'tw_llvm_wgsl_indexed');
      assert.deepEqual([call.instance,call.environment,call.symbol,call.group,call.binding],
        [compiler,environment,producer,3,23]);
      assert.equal(call.source,await outputText(page,'editor'));
      const [p] = ops(r,'pipeline');
      assert.equal(p.device,device); assert.notEqual(p.pipeline,pipeline); pipeline = p.pipeline;
    }
    assert.deepEqual(ops(r,'bind').map(e=>e.pipeline),Array(16).fill(pipeline));
    assert.deepEqual(ops(r,'submit').map(e=>e.queue),[queue]);
    assert.ok(ops(r,'done').some(e=>e.queue===queue && e.time>=ops(r,'submit')[0].time && e.time<=ops(r,'mapped')[0].time));
    const packets = ops(r,'mapped').map(e=>Buffer.from(e.bytes));
    assert.deepEqual(packets.map(b=>b.length),Array(16).fill(288));
    const bytes = Buffer.concat(packets);
    await writeFile(out+'/'+name+'.gpu',bytes);
    assert.deepEqual(bytes,await readFile(new URL('../fixtures/script_compute/'+oracle+'.bin',import.meta.url)));
    assert.match(r.panel,/4608 mapped bytes/);
    console.log(name,hash(bytes));
    return r;
  }
  await run('original','original');
  await edit(divide(32)); await run('div32','div32');
  await edit(divide(9)); const accepted = (await run('div9','edited')).accepted;
  await edit(original); await fault('hold'); await click(); await reply('stale-pending','held');
  await edit(divide(9).replace('count / 9',')'));
  async function reject(name) {
    await click(); const r = await reply(name);
    assert.ok(r.error); assert.equal(r.worker,worker); assert.equal(r.accepted,accepted);
    assert.equal(r.panel,r.error);
    assert.equal(ops(r,'tw_llvm_wgsl_indexed')[0].instance,compiler);
    assert.equal(ops(r,'tw_llvm_wgsl_indexed').length,1);
    assert.equal(ops(r,'submit').length,0);
    return r;
  }
  const bad = await reject('malformed');
  assert.equal(bad.file,'controls.tower'); assert.equal(bad.offset,317);
  assert.equal(ops(bad,'discard_compute').length,1);
  assert.equal(ops(bad,'module').length,0);
  await run('after-malformed','edited',false);
  await edit(original); await fault('invalid');
  const refused = await reject('device-refused');
  assert.ok(ops(refused,'pop').some(e=>e.error)); assert.equal(ops(refused,'pipeline').length,0);
  await run('after-device-refusal','edited',false);
  // The driver refused the original text. Editing and restoring exactly those
  // bytes creates a new observation even with no Execute between the edits.
  await edit(divide(32)); await edit(original); await run('restored','original');
  await edit(divide(9)); await fault('hold'); await click(); await reply('switch-pending','held');
  await page.locator('#project-kind').selectOption('example:memory');
  const closed = await reply('switch','closed');
  assert.equal(closed.worker,worker); assert.equal(closed.error,undefined);
  assert.equal(ops(closed,'submit').length,0);
  assert.equal(ops(closed,'close_compute')[0].instance,application);
  assert.deepEqual(ops(closed,'destroy').map(e=>[e.device,e.depth]),[[device,0]]);
  assert.ok(ops(closed,'done').at(-1).time <= ops(closed,'destroy')[0].time);
  const retired = worker; worker = pipeline = undefined;
  await page.locator('#project-kind').selectOption(project);
  assert.equal(await outputText(page,'editor'),divide(9));
  await run('reopened','edited');
  assert.notEqual(retired,worker);
  const download = page.waitForEvent('download');
  await page.locator('#save').click();
  const zip = out + '/saved.zip';
  await (await download).saveAs(zip);
  const saved = await importProject(new Blob([await readFile(zip)]));
  assert.equal(saved.shaderPackage.scriptSelector,undefined);
  assert.equal(saved.files.find(f => f.path === saved.active).text,divide(9));
  async function retire(label) {
    await page.locator('#project-kind').selectOption('example:memory');
    assert.equal((await reply(label,'closed')).error,undefined);
    worker = pipeline = undefined;
  }
  await retire('saved-close'); await open(zip); await run('zip-reopened','edited');

  // Both exports stay in the application. Only the alias passed by replace_compute changes.
  await retire('zip-close');
  const app = saved.files[0], moved = 'variants/relocated.tower';
  const selector = saved.files.find(f => f.path === 'live/select.tower');
  selector.path = 'live/choice.tower';
  app.text = app.text.replace('import select as palette;', 'import choice as palette;');
  selector.text = selector.text.replace('as kernel;', 'as kernel;\nimport script "../' + moved + '" as alternate;')
    + '\nexport fn different_name(): live.IndexedComputeKey { return live.webgpu_indexed_compute_key(alternate.relocated_words); }\n';
  const alternateText = by => divide(by).split('export fn zero_divisor')[0].replace('fn branch_effect(', 'fn relocated_words(');
  saved.files.push({path:moved,text:alternateText(32)});
  const archive = async name => open({name,mimeType:'application/zip',buffer:Buffer.from(await exportProject(saved).arrayBuffer())});
  await archive('both.zip');
  await run('both-original-choice','edited');
  await page.locator('#file-tree button[data-path="live/app.tower"]').click();
  app.text = app.text.replace('palette.packet_kernel','palette.different_name');
  await edit(app.text);
  await page.locator('#file-tree button[data-path="' + moved + '"]').click();
  worker = pipeline = undefined;
  producer = 'relocated_words';
  const alternate = await run('relocated','div32');
  await edit(alternateText(32).replace('fn relocated_words(', 'fn removed('));
  await click();
  const missing = await reply('missing-declaration');
  assert.match(missing.error,/Missing indexed compute producer 'relocated_words'/);
  assert.equal(missing.file,moved);
  assert.equal(missing.accepted,alternate.accepted);
  assert.equal(ops(missing,'submit').length,0);
  await run('missing-last-good','div32',false);
  await edit(alternateText(9)); await run('repaired','edited');
  const renamedSave = page.waitForEvent('download');
  await page.locator('#save').click();
  const renamedZip = out + '/renamed.zip';
  await (await renamedSave).saveAs(renamedZip);
  await retire('renamed-close'); await open(renamedZip); await run('renamed-reopened','edited');
  await page.locator('#file-tree button[data-path="live/choice.tower"]').click();
  await edit(selector.text.replace('alternate.relocated_words','wrong_stage')
    + '\nfn wrong_stage(vertex: f32*): f32 { return vertex[0]; }\n');
  await click();
  const wrong = await reply('incompatible-stage');
  assert.ok(wrong.error);
  assert.equal(wrong.file,selector.path);
  assert.equal(ops(wrong,'module').length + ops(wrong,'submit').length,0);

});
