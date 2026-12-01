import {writeFile} from 'node:fs/promises';
import {test, expect} from './worker-lifecycle.mjs';
import {savedProject} from './project-helpers.mjs';

// Keep the real Engine promise pending. Releasing a held reply calls its original
// handler with the original MessageEvent, including the worker's checked receipt.
function observeAnalysis(holdInitialLoad) {
  const probe = window.scriptTrial = {events:[], armed:false};
  localStorage.setItem('tower-project-selected-v1', 'example:script_import');
  const record = (kind, fields) => probe.events.push({ms:performance.now(), kind, ...fields});
  let owner = 0;
  window.Worker = class extends Worker {
    constructor(url, options) {
      super(url, options);
      const name = new URL(url, location.href).pathname.split('/').pop();
      if (name === 'execution-worker.js') {
        let backend;
        this.addEventListener('message', event => {
          const data = event.data;
          if (data.backend) backend = data.backend;
          if (data.trialWrite) {
            event.stopImmediatePropagation();
            record('stdout', {backend, ...data.trialWrite});
          } else if (data.guestStarted || data.result) {
            record('host', {backend, id:data.id, entered:data.guestStarted, result:data.result});
          }
        });
      }
      if (name !== 'worker.js') return;
      const worker = ++owner;
      const post = this.postMessage.bind(this);
      this.postMessage = (data, ...transfer) => {
        if (holdInitialLoad && data.scriptCommand?.action === 'load') {
          holdInitialLoad = false;
          probe.armed = true;
        }
        if (data.method) record('request', {worker, id:data.id, project:data.projectId,
          path:data.activePath, command:data.scriptCommand, files:data.files.map(({path,text}) => ({path,text}))});
        return post(data, ...transfer);
      };
      this.addEventListener('message', event => {
        const {id, result, error} = event.data;
        record('reply', {worker, id, error, end:result?.end, script:result?.script});
        if (!probe.armed) return;
        probe.armed = false;
        event.stopImmediatePropagation();
        const handler = this.onmessage;
        probe.held = id;
        probe.release = holdNext => {
          record('release', {worker, id});
          probe.held = null;
          probe.armed = holdNext;
          handler.call(this, event);
        };
      });
    }
  };
}

// Observe the three ordinary execution backends at their Wasm import boundary.
// The two interpreters pass a JSON foreign call. LLVM calls the import directly.
function observeWrites() {
  const instantiate = WebAssembly.instantiate;
  WebAssembly.instantiate = async (module, imports, ...rest) => {
    let instance;
    const record = (stream, size, written) => self.postMessage({trialWrite:{
      stream:Number(stream), size:Number(size), written:Number(written),
    }});
    const write = imports?.env?.platform_write;
    if (write) imports.env.platform_write = (stream, pointer, size) => {
      const written = write(stream, pointer, size);
      record(stream, size, written);
      return written;
    };
    const foreign = imports?.tower_host?.call;
    if (foreign) {
      const observe = (handle, request) => {
        const memory = new Uint8Array(instance.exports.memory.buffer);
        const {name, args} = JSON.parse(new TextDecoder().decode(memory.slice(request, memory.indexOf(0, request))));
        const result = foreign(handle, request);
        if (name === 'platform_write') record(args[0], args[2], result);
        return result;
      };
      imports.tower_host.call = imports.env.tw_foreign_call = observe;
    }
    instance = await instantiate(module, imports, ...rest);
    return instance;
  };
}

async function startTrial(page, holdInitialLoad = false) {
  const errors = [], probes = [];
  page.on('pageerror', error => errors.push(error.message));
  await page.addInitScript(observeAnalysis, holdInitialLoad);
  page.on('worker', worker => {
    if (new URL(worker.url()).pathname.endsWith('/execution-worker.js'))
      probes.push(worker.evaluate(observeWrites));
  });
  await page.goto('/');
  return {errors, probes};
}

async function editSource(page, source) {
  await page.locator('#editor .cm-content').click();
  await page.keyboard.press('ControlOrMeta+a');
  await page.keyboard.insertText(source);
}

function checkHost(events) {
  const writes = events.filter(e => e.kind === 'stdout');
  expect(writes.map(e => e.backend).sort()).toEqual(['fast','interpreter','llvm']);
  for (const write of writes) expect(write).toMatchObject({stream:1, size:13, written:13});
  const entered = events.filter(e => e.kind === 'host' && e.entered);
  expect(entered.map(e => e.backend).sort()).toEqual(['fast','interpreter','llvm']);
}

async function checkFresh(context, files, input, value) {
  const page = await context.newPage();
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  try {
    await page.addInitScript(observeAnalysis, false);
    await page.goto('/');
    await expect(page.locator('#program-input')).toHaveValue(input);
    await expect(page.locator('#script-result')).toHaveText(
      'Recorded · generation 1 · value ' + value + ' · 1 guest entry · 1 compilation');
    const events = await page.evaluate(() => window.scriptTrial.events);
    const load = events.find(e => e.command?.action === 'load');
    expect(load.files).toEqual(files);
    expect(load.command.input).toBe(input);
    expect(errors).toEqual([]);
    return events;
  } finally { await page.close(); }
}

test('overlapping source and stdin edits keep the latest script result', async ({page, context}, info) => {
  test.setTimeout(120000);
  const states = [];
  const {errors, probes} = await startTrial(page);
  const input = page.locator('#program-input'), guest = page.locator('#script-result');
  const initial = 'Recorded · generation 1 · value 21 · 1 guest entry · 1 compilation';
  async function capture(label) {
    states.push(await page.evaluate(label => {
      const text = id => document.getElementById(id).textContent;
      return {label, url:location.href, timeOrigin:performance.timeOrigin, project:document.querySelector('#project-kind').value,
        file:text('filename'), input:document.querySelector('#program-input').value, guest:text('script-result'),
        host:text('execution-output'), sameHostLine:document.querySelector('#execution-output').firstChild === window.hostLine,
        status:text('status'), execution:text('execution-status'), sourceStatus:text('script-source-status'),
        diagnostic:document.querySelector('#editor-error').hidden ? null : text('editor-error'),
        held:window.scriptTrial.held};
    }, label));
  }
  async function open(path) {
    await page.locator('#file-tree button[data-path="' + path + '"]').click();
    await expect(page.locator('#status')).toContainText('Complete');
  }
  const arm = () => page.evaluate(() => {window.scriptTrial.armed = true;});
  async function held(value, entries, compilations) {
    await page.waitForFunction(() => window.scriptTrial.held);
    const receipt = await page.evaluate(() => window.scriptTrial.events.find(e =>
      e.kind === 'reply' && e.id === window.scriptTrial.held).script.receipt);
    expect(receipt).toMatchObject({value, entries, compilations});
  }
  const release = holdNext => page.evaluate(next => window.scriptTrial.release(next), holdNext);
  let freshEvents;
  try {
    await expect(guest).toHaveText(initial);
    await expect(page.locator('#execution-status')).toContainText('Finished');
    await expect(page.locator('#execution-output')).toHaveText('Host started\n');
    await page.evaluate(() => {window.hostLine = document.querySelector('#execution-output').firstChild;});
    await capture('original host and script');
    const original = await savedProject(page);
    const score = original.files.find(file => file.path === 'scripts/score.tower').text.replace('& 31','& 15');
    const offset = original.files.find(file => file.path === 'scripts/offset.tower').text;
    await open('scripts/score.tower');
    await arm();
    await editSource(page, score);
    await held(5,1,2);
    await input.fill('Q1');
    await input.fill('R1');
    await capture('source reply held, two inputs offered');
    await release(true);
    await held(7,1,2);
    await capture('latest input reply held after releasing source');
    expect.soft(await guest.textContent(), 'obsolete source receipt published during input repair').toBe(initial);
    await release(false);
    const repaired = 'Input repair · generation 2 · value 7 · 1 guest entry · 2 compilations';
    await expect(guest).toHaveText(repaired);
    await capture('source then input');

    await open('scripts/offset.tower');
    await arm();
    await input.fill('R2'); // second byte is unread
    await held(7,0,2);
    await editSource(page, offset.replace('+ 5','+ 11'));
    await editSource(page, offset.replace('+ 5','^ 5')); // 2 + 5 and 2 ^ 5 are both 7
    await capture('unread input reply held, two dependency revisions offered');
    await release(true);
    await held(7,1,3);
    await capture('dependency reply held after releasing unread input');
    expect(await guest.textContent()).toBe(repaired);
    await release(false);
    await expect(guest).toHaveText('Recorded · generation 3 · value 7 · 1 guest entry · 3 compilations');
    await capture('input then dependency');
    await arm();
    await input.fill('S2');
    await held(6,1,3); // XOR now differs from addition.
    await editSource(page, offset.replace('+ 5', '+ missing'));
    await release(true);
    await held(6,0,4);
    await capture('refusal held after releasing read input');
    expect(await guest.textContent()).toBe('Recorded · generation 3 · value 7 · 1 guest entry · 3 compilations');
    await release(false);
    await expect(guest).toContainText('missing');
    await expect(guest).toContainText('generation 3 · value 6 · 0 guest entries · 4 compilations');
    await capture('rejected dependency');
    await input.fill('S4');
    await expect(guest).toHaveText('Input repair · generation 3 · value 6 · 0 guest entries · 4 compilations');
    await capture('unread edit on surviving generation');
    const recovery = offset.replace('+ 5', '+ 7');
    await editSource(page, recovery);
    await expect(guest).toHaveText('Recorded · generation 4 · value 10 · 1 guest entry · 5 compilations');
    await capture('recovered');
    await open('scripts/score.tower');
    await editSource(page, score.replace('bytes[0]', 'bytes[1]'));
    await expect(guest).toHaveText('Recorded · generation 5 · value 11 · 1 guest entry · 6 compilations');
    await capture('recovered script now reads the previously unread byte');
    await expect(page.locator('#project-storage')).toHaveText('Saved in browser');
    expect(states.every(s => s.sameHostLine && s.project === original.id && s.timeOrigin === states[0].timeOrigin)).toBe(true);
    await Promise.all(probes);
    const events = await page.evaluate(() => window.scriptTrial.events);
    checkHost(events);
    const requests = events.filter(e => e.kind === 'request');
    expect(requests.every(r => r.project === original.id && r.worker === requests[0].worker)).toBe(true);
    expect(requests.flatMap(r => r.command ? [r.command.input] : [])).toEqual(['P0','R1','R2','S2','S4']);
    expect(requests.some(r => r.files.some(f => f.text === offset.replace('+ 5','+ 11')))).toBe(false);

    freshEvents = await checkFresh(context, requests.at(-1).files, states.at(-1).input, 11);
    expect(errors).toEqual([]);
  } finally {
    const path = info.outputPath('script-overlap.json');
    const events = await page.evaluate(() => window.scriptTrial?.events);
    await writeFile(path, JSON.stringify({states, events, errors, freshEvents}, null, 2));
    await info.attach('script overlap', {path, contentType:'application/json'});
  }
});

test('source and input queued during first load reach the same script history', async ({page, context}, info) => {
  test.setTimeout(90000);
  const {errors, probes} = await startTrial(page, true);
  const guest = page.locator('#script-result');
  const stages = [];
  let freshEvents;
  try {
    await page.waitForFunction(() => window.scriptTrial.held);
    await expect(page.locator('#execution-status')).toContainText('Finished');
    const original = await savedProject(page);
    const score = original.files.find(f => f.path === 'scripts/score.tower').text.replace('& 31','& 15');
    await page.locator('#program-input').fill('Q1');
    await page.locator('#file-tree button[data-path="scripts/score.tower"]').click();
    await editSource(page, score);
    stages.push(await guest.textContent());
    await page.evaluate(() => window.scriptTrial.release(true));
    await page.waitForFunction(() => window.scriptTrial.held);
    stages.push(await guest.textContent());
    await page.evaluate(() => window.scriptTrial.release(false));
    await expect(page.locator('#status')).toContainText('Complete');
    stages.push(await guest.textContent());
    const events = await page.evaluate(() => window.scriptTrial.events);
    const requests = events.filter(e => e.kind === 'request');
    const latest = requests.at(-1);
    expect(latest.files.find(f => f.path === 'scripts/score.tower').text).toBe(score);
    expect(latest.command.input).toBe('Q1');
    expect(stages.slice(0,2)).toEqual(['','']);
    // Record the edited body on the accepted P0, then apply Q1 to that history.
    expect.soft(events.find(e => e.kind === 'reply' && e.id === latest.id).script.receipt)
      .toMatchObject({value:6, generation:'2', entries:2, compilations:2});
    expect.soft(stages[2]).toContain('generation 2 · value 6 · 2 guest entries · 2 compilations');
    await Promise.all(probes);
    checkHost(events);
    await expect(page.locator('#project-storage')).toHaveText('Saved in browser');
    freshEvents = await checkFresh(context, latest.files, latest.command.input, 6);
    expect(errors).toEqual([]);
  } finally {
    const events = await page.evaluate(() => window.scriptTrial.events);
    const path = info.outputPath('initial-load.json');
    await writeFile(path, JSON.stringify({events, stages, freshEvents, errors}, null, 2));
    await info.attach('first load', {path, contentType:'application/json'});
  }
});
