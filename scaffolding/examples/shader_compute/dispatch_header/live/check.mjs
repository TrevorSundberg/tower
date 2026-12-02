import assert from 'node:assert/strict';
import {mkdir, readFile, writeFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {chromium} from '../../../../../playground/node_modules/playwright/index.mjs';

const [url, oracles, out] = process.argv.slice(2);
if (!out) throw Error('Expected example URL, oracle directory and output directory');
await mkdir(out,{recursive:true});
const hash = bytes => createHash('sha256').update(bytes).digest('hex');

// Observe actual compiler exports and WebGPU objects, independently of guest handles.
function observe() {
  const worker = crypto.randomUUID(), ids = new WeakMap(), events = [];
  let serial = 0;
  const id = object => {
    if (!ids.has(object)) ids.set(object,++serial);
    return ids.get(object);
  };
  const event = (op,fields = {}) => events.push({op,...fields,time:performance.now()});
  function wrap(type,name,call) {
    const method = type.prototype[name];
    type.prototype[name] = function(...args) { return call(this,method.bind(this),args); };
  }
  const digest = async bytes => Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',bytes)),
    byte => byte.toString(16).padStart(2,'0')).join('');
  const fetchResource = self.fetch.bind(self);
  self.fetch = async (...args) => {
    const response = await fetchResource(...args);
    const bytes = await response.clone().arrayBuffer();
    event('fetch',{url:response.url, size:bytes.byteLength, sha256:await digest(bytes)});
    return response;
  };
  const instantiate = WebAssembly.instantiate.bind(WebAssembly);
  WebAssembly.instantiate = async (...args) => {
    const result = await instantiate(...args);
    const e = result.exports;
    if (!e?.tw_llvm_compute_symbol) {
      if (result.instance?.exports.dispatch_compute) event('application',{instance:id(result.instance),sha256:await digest(args[0])});
      return result;
    }
    const exports = {...e,tw_llvm_compute_symbol(ptr,size,environment,selector,group,binding) {
      const bytes = new Uint8Array(e.memory.buffer);
      const decode = (start,end) => new TextDecoder().decode(bytes.subarray(start,end));
      event('compile',{compiler:id(result),environment, source:decode(ptr,ptr+size),
        selector:decode(selector,bytes.indexOf(0,selector)), group,binding});
      return e.tw_llvm_compute_symbol(ptr,size,environment,selector,group,binding);
    }};
    return {exports};
  };
  wrap(GPUAdapter,'requestDevice',async (adapter,call,args) => {
    const device = await call(...args);
    const info = Object.fromEntries(['vendor','description','device','backend','driver','isFallbackAdapter'].map(k=>[k,adapter.info[k]]));
    event('device',{id:id(device),info});
    return device;
  });
  let corrupt = false, hold, resume;
  self.addEventListener('message',({data}) => { corrupt = data.injectInvalidModule === true;
    if (data.holdPipeline) hold = new Promise(resolve => { resume = resolve; });
    if (data.command === 'close') resume?.(); });
  wrap(GPUDevice,'createShaderModule',(device,call,[d]) => {
    const module = call(corrupt ? {...d,code:'invalid_wgsl'} : d);
    event('module',{id:id(module), device:id(device), wgsl:d.code,corrupt});
    return module;
  });
  wrap(GPUDevice,'createComputePipelineAsync',async (device,call,[d]) => {
    const pipeline = await call(d);
    if (hold) { self.postMessage({id:'pending'}); await hold; }
    event('pipeline',{id:id(pipeline), device:id(device), module:id(d.compute.module)});
    return pipeline;
  });
  wrap(GPUComputePassEncoder,'setPipeline',(_,call,[p]) => { event('bind',{pipeline:id(p)}); return call(p); });
  wrap(GPUComputePassEncoder,'dispatchWorkgroups',(_,call,args) => { event('dispatch',{args}); return call(...args); });
  wrap(GPUQueue,'submit',(queue,call,args) => { const r=call(...args); event('submit',{queue:id(queue)}); return r; });
  wrap(GPUQueue,'onSubmittedWorkDone',async (queue,call,args) => { await call(...args); event('done',{queue:id(queue)}); });
  wrap(GPUBuffer,'mapAsync',async (buffer,call,args) => { await call(...args); event('map',{buffer:id(buffer)}); });
  wrap(GPUDevice,'destroy',(device,call,args) => { event('destroy',{device:id(device)}); return call(...args); });
  const post = self.postMessage.bind(self);
  self.postMessage = (data,...args) => post({...data,worker,events:events.splice(0)},...args);
}

const browser = await chromium.launch({executablePath:process.env.CHROMIUM,args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--ignore-gpu-blocklist',
  '--enable-features=Vulkan','--disable-vulkan-surface','--use-angle=vulkan']});
try {
  const page = await browser.newPage();
  await page.context().route('**/live/worker.mjs', async route => {
    const response = await route.fetch();
    await route.fulfill({response,body:'('+observe+')();\n'+await response.text()});
  });
  await page.addInitScript(() => {
    window.replies = [];
    window.Worker = class extends Worker {
      postMessage(data,...args) {
        super.postMessage({...data,...window.nextFault},...args);
        window.nextFault = undefined;
      }
      constructor(...args) {
        super(...args);
        window.projectWorker = this;
        this.addEventListener('message',({data}) => {
          window.replies.push({...data, packets:data.packets?.map(bytes=>Array.from(bytes))});
        });
      }
    };
  });
  await page.goto(url);
  let sequence = 0, revision = 1, current, worker, compiler, environment;
  const events = (reply,op) => reply.events.filter(e=>e.op === op);
  async function reply(label) {
    await page.waitForFunction(n=>window.replies.length > n,sequence);
    const r = await page.evaluate(n=>window.replies[n],sequence++);
    await writeFile(out+'/'+label+'.json',JSON.stringify(r,null,2)+'\n');
    worker ??= r.worker;
    assert.equal(r.worker,worker);
    return r;
  }
  const opened = await reply('open');
  assert.equal(opened.path,'controls.tower',opened.error);
  const original = opened.text, edited = original.replace('count / 7','count / 9');
  const divided32 = original.replace('count / 7','count / 32');
  assert.notEqual(edited,original);
  const [device] = events(opened,'device');
  assert.equal(events(opened,'device').length,1);
  assert.equal(events(opened,'application').length,1);
  assert.equal(device.info.isFallbackAdapter,false);
  assert.ok(device.info.driver && device.info.device);
  async function adoption(label,success,expectedCode) {
    const r = await reply(label);
    assert.equal(events(r,'fetch').length,0);
    const [call] = events(r,'compile');
    assert.equal(events(r,'compile').length,1);
    compiler ??= call.compiler;
    environment ??= call.environment;
    assert.deepEqual([call.compiler,call.environment,call.selector,call.group,call.binding],
      [compiler,environment,'selected_compute',3,23]);
    const sourceFile = label === 'initial' ? 'app.tower' : 'select.tower';
    assert.equal(call.source,await readFile(new URL(sourceFile,import.meta.url),'utf8'));
    assert.equal(events(r,'device').length+events(r,'application').length+events(r,'submit').length,0);
    if (success) {
      assert.equal(r.error,undefined);
      const [pipeline] = events(r,'pipeline'), [module] = events(r,'module');
      assert.equal(pipeline.device,device.id);
      assert.equal(pipeline.module,module.id);
      if (expectedCode) assert.equal(hash(module.wgsl),expectedCode);
      assert.equal(r.accepted,revision);
      assert.notEqual(r.pipeline,current?.guest);
      assert.notEqual(pipeline.id,current?.gpu);
      current = {accepted:r.accepted,guest:r.pipeline,gpu:pipeline.id};
    } else {
      assert.ok(r.error);
      assert.equal(events(r,'pipeline').length,0);
      assert.deepEqual([r.accepted,r.pipeline],[current.accepted,current.guest]);
    }
    return r;
  }
  async function edit(label,text,ok,code) {
    revision++;
    await page.locator('#source').fill(text);
    await page.locator('#apply').click();
    return adoption(label,ok,code);
  }
  async function dispatch(label,reference) {
    await page.locator('#dispatch').click();
    const r = await reply(label);
    assert.equal(r.error,undefined);
    assert.deepEqual([r.accepted,r.pipeline],[current.accepted,current.guest]);
    assert.equal(events(r,'compile').length+events(r,'device').length+events(r,'pipeline').length,0);
    assert.deepEqual(events(r,'bind').map(e=>e.pipeline),Array(16).fill(current.gpu));
    assert.equal(events(r,'dispatch').length,16);
    assert.equal(events(r,'submit').length,1);
    const ops = r.events.map(e=>e.op);
    assert.ok(ops.indexOf('submit') < ops.indexOf('done') && ops.indexOf('done') < ops.indexOf('map'));
    assert.equal(events(r,'map').length,16);
    assert.deepEqual(r.packets.map(p=>p.length),Array(16).fill(288));
    const actual = Buffer.concat(r.packets.map(p=>Buffer.from(p)));
    await writeFile(out+'/'+label+'.gpu',actual);
    const cpu = await readFile(oracles+'/'+reference+'.cpu');
    assert.deepEqual(actual,cpu.subarray(-actual.length));
    console.log(label,r.accepted,r.pipeline,current.gpu,actual.length,hash(actual));
  }
  const seven = '8b0e0cb5fd6d358f308059faaf2e8493196ca127c22bba6341cd5f25954afed7';
  const nine = '82c67f515e839ad8c7fa4280385c1aa18eb07b79aa20d3aa72a822a150c88293';
  await adoption('initial',true,seven);
  await dispatch('original','original');
  await edit('to32',divided32,true);
  await dispatch('div32','div32');
  await edit('to9',edited,true,nine);
  await dispatch('edited','edited');
  const bad = await edit('malformed',edited.replace('count / 9',')'),false);
  assert.equal(bad.errorFile,opened.path);
  assert.equal(events(bad,'module').length,0);
  await dispatch('after-refusal','edited');
  // A device rejection exercises the pending request and has its own dispatch.
  await page.evaluate(()=>{ window.nextFault = {injectInvalidModule:true}; });
  const fault = await edit('device-refusal',original,false);
  assert.equal(events(fault,'module')[0].corrupt,true);
  await dispatch('after-device-refusal','edited');
  await edit('repair',original,true,seven);
  await dispatch('restored','original');

  // Hold an actual device request and close while Tower still owns it.
  await page.evaluate(()=>{ window.nextFault = {holdPipeline:true}; });
  await page.locator('#source').fill(edited);
  await page.locator('#apply').click();
  assert.equal((await reply('pending')).id,'pending');
  await page.evaluate(()=>projectWorker.postMessage({command:'close',id:'close'}));
  const cancelled = await reply('retiring');
  assert.match(cancelled.error,/closing/);
  assert.equal(cancelled.accepted,current.accepted);
  assert.equal(cancelled.pipeline,current.guest);
  const closed = await reply('close');
  assert.equal(closed.error,undefined);
  assert.equal(events(closed,'destroy')[0].device,device.id);
  console.log(browser.version(),JSON.stringify(device.info),'worker',worker);
} finally { await browser.close(); }
