import {readFile} from 'node:fs/promises';
import {test, expect} from './worker-lifecycle.mjs';
import {expectGraphWork} from './project-helpers.mjs';

// Delay one real terminal event on its way from Graph to the page. Release it
// through the same worker's event listeners after the request has retired.
function observeGraph() {
  window.graphReplies = [];
  const events = window.executionWorkerEvents = [];
  const encoder = new TextEncoder();
  const record = (kind, details) => {
    if (events.length === 128) events.shift();
    events.push({ms:Math.round(performance.now()),kind,...details});
  };
  document.addEventListener('input', event => {
    if (event.target?.id === 'program-input') record('edit',{bytes:encoder.encode(event.target.value).length});
  }, true);
  let nextWorker = 0;
  window.Worker = class extends Worker {
    constructor(...args) {
      super(...args);
      this.logId = ++nextWorker;
      this.addEventListener('error', event => record('worker error',{worker:this.logId,error:event.message}));
      this.addEventListener('message', event => {
        const {id, backend, result, trace, stream} = event.data;
        const {phase, error, graphInputRejected, ready} = event.data;
        if (backend && (phase || error || result || ready)) {
          record('reply',{worker:this.logId,id,backend,phase,ready,status:result?.status,
            error:error ?? result?.error,acceptedRevision:graphInputRejected?.acceptedRevision,
            revision:stream?.revision,previousRevision:stream?.previousRevision,omitted:trace?.omitted});
        }
        if (backend !== 'interpreter' || !stream || result?.status !== 'done') return;
        if (window.holdGraph) {
          window.holdGraph = false;
          event.stopImmediatePropagation();
          record('hold',{worker:this.logId,id});
          window.delayedGraph = {id, stream, release:() => {
            record('release',{worker:this.logId,id});
            this.dispatchEvent(new MessageEvent('message',{data:event.data}));
          }};
        } else {
          window.graphReplies.push({id, trace, stream});
        }
      });
    }
    postMessage(message, ...options) {
      if (message?.backend || message?.command) {
        record('post',{worker:this.logId,id:message.id,backend:message.backend,command:message.command,
          displayedRevision:message.displayedStreamId,
          stdinBytes:typeof message.stdin === 'string' ? encoder.encode(message.stdin).length : undefined});
      }
      return super.postMessage(message,...options);
    }
    terminate() {
      record('terminate',{worker:this.logId});
      return super.terminate();
    }
  };
}

function paneSnapshot() {
  return ['execution-output','fast-output','llvm-output'].map(id => {
    const pane = document.getElementById(id);
    let cursor = 0;
    const marks = [];
    for (const node of pane.childNodes) {
      const end = cursor + new TextEncoder().encode(node.textContent).length;
      if (node.nodeName === 'MARK') marks.push({start:cursor,end,text:node.textContent,
        invocation:Number(node.dataset.invocation),occurrence:Number(node.dataset.occurrence),title:node.title});
      cursor = end;
    }
    return {id, text:pane.textContent, html:pane.innerHTML, marks, stream:JSON.parse(pane.getAttribute('data-stream'))};
  });
}

for (const profile of ['bundled','standard']) {
  test(profile + ' automatic stdin edits highlight the changed stdout bytes in all three panes', {tag:profile === 'standard' ? '@desktop-only' : '@mobile-only'}, async ({page}, info) => {
    test.setTimeout(90000);
    if (profile === 'standard') await page.addInitScript(() => sessionStorage.setItem('tower.compiler-isolation-attempt','1'));
    await page.addInitScript(() => localStorage.setItem('tower-project-selected-v1','example:base64'));
    await page.addInitScript(observeGraph);
    await page.goto('/playground/');
    const input = page.locator('#program-input'), status = page.locator('#execution-status');
    await expect(page.locator('#project-kind')).toHaveValue('example:base64');
    await expect(page.locator('#auto-execute')).toBeChecked();
    expect(await page.evaluate(() => crossOriginIsolated)).toBe(profile === 'bundled');
    const runs = [];
    async function observe(text) {
      const expected = Buffer.from(text).toString('base64');
      await expect(page.locator('#execution-output')).toHaveJSProperty('textContent',expected,
        runs.length ? {} : {timeout:45000});
      await expect(status).toHaveText('Finished · backends match', {timeout:45000});
      const panes = await page.evaluate(paneSnapshot);
      for (const pane of panes) expect(pane.text).toBe(expected);
      const reply = await page.evaluate(() => window.graphReplies.at(-1));
      expect(reply.stream).toEqual(panes[0].stream);
      if (runs.length) expect(reply.id).toBeGreaterThan(runs.at(-1).reply.id);
      runs.push({text,panes,reply});
      return panes;
    }
    async function edit(text) {
      await input.fill(text);
      return observe(text);
    }
    await observe('catdogx');
    await edit('catdoge');
    await edit('catdwge');
    await page.locator('#execute').click();
    await page.waitForFunction(id => window.graphReplies.at(-1)?.id > id,runs.at(-1).reply.id);
    await observe('catdwge');
    await edit('catdoge');
    await edit('cat');

    // Queue a mark-bearing result across cancellation or worker settlement.
    await page.evaluate(() => { window.holdGraph = true; });
    await input.fill('catdwge');
    await page.waitForFunction(() => !!window.delayedGraph);
    const held = await page.evaluate(() => ({id:window.delayedGraph.id,stream:window.delayedGraph.stream}));
    if (profile === 'standard') {
      await page.locator('#cancel-execution').click();
      await expect(status).toHaveText('Cancelled');
    } else {
      // Deliver during the superseding input handler's worker settlement.
      await input.evaluate(el => el.addEventListener('input',() => window.delayedGraph.release(),{once:true}));
    }
    const accepted = await edit('catdog');
    expect(runs.at(-1).reply.id).toBeGreaterThan(held.id);
    if (profile === 'standard') await page.evaluate(() => window.delayedGraph.release());
    expect(await page.evaluate(paneSnapshot)).toEqual(accepted);
    await expect(status).toHaveText('Finished · backends match');
    await info.attach('automatic-stdout.json',{body:JSON.stringify({runs,held}),contentType:'application/json'});

    // Independent byte offsets for these Base64 inputs, including a same-value
    // replay and a truncation whose entire surviving prefix is unchanged.
    const expectedChanges = [[[0,4],[4,8],[8,12]],[[8,10]],[[5,7]],[],[[5,7]],[]];
    for (const [index, changes] of expectedChanges.entries()) {
      const {panes,reply} = runs[index];
      const [graph,fast,llvm] = panes;
      expect(llvm.stream).toMatchObject({backend:'llvm',revision:graph.stream.revision});
      expect(llvm.marks.map(({start,end}) => [start,end])).toEqual(changes);
      expect(llvm.marks.map(mark => mark.occurrence)).toEqual(llvm.stream.outputChanges.map(change => change.occurrence));
      expect(fast.stream).toMatchObject({backend:'fast',revision:graph.stream.revision});
      for (const pane of [graph,fast]) {
        expect(pane.marks.map(({start,end}) => [start,end])).toEqual(changes);
        expect(pane.stream.outputChanges.map(({outputStart,outputEnd}) => [outputStart,outputEnd])).toEqual(changes);
        expect(pane.stream.stdoutEdges).toEqual(changes.flat());
        for (const mark of pane.marks) {
          const write = pane.stream.effects.find(effect => effect.stream === 1 && effect.occurrence === mark.occurrence);
          expect(write).toBeDefined();
          expect(write.offset).toBeLessThanOrEqual(mark.start);
          expect(write.offset + write.length).toBeGreaterThanOrEqual(mark.end);
        }
      }
      for (const [i,mark] of graph.marks.entries()) {
        const change = graph.stream.outputChanges[i];
        const call = reply.trace.calls.find(call => call.id === mark.invocation);
        expect(call).toMatchObject({id:change.id,name:'platform_write',site:change.site});
        expect(call.outputStart).toBeLessThanOrEqual(mark.start);
        expect(call.outputEnd).toBeGreaterThanOrEqual(mark.end);
        expect(mark.title).toContain(call.site.file + ' bytes [' + call.site.start + ', ' + call.site.end + ')');
      }
    }
    const displayed = runs[5].reply;
    expect(accepted[0].stream).toMatchObject({
      retained:true,previousRevision:displayed.id,previousBytes:4,stdoutEdges:[4,8],
    });
    expect(held.id).toBeGreaterThan(displayed.id);
    expect(accepted[0].marks.map(mark => mark.text)).toEqual(['ZG9n']);
    expect(runs[2].panes[0].marks[0].text).toBe('Hd');
    expect(runs[5].reply.trace.calls.filter(call => call.name === 'platform_read')).toHaveLength(1);
    expect(runs[5].panes[0].stream.outputCalls).toHaveLength(0);
    expect(held.stream.outputChanges.length).toBeGreaterThan(0);
    if (profile === 'bundled') {
      // The bounded source trace can omit rows while still recording the final write call.
      const base = 'catdoge'.repeat(12);
      const extended = await edit(base);
      const length = Buffer.byteLength(base) / 3 * 4;
      expect(runs.at(-1).reply.trace.omitted).toBeGreaterThan(0);
      const lastChange = extended[0].stream.outputChanges.at(-1);
      expect(lastChange).toMatchObject({outputEnd:length,site:{file:'main.tower',origin:'source'}});
      const write = extended[0].stream.effects.find(effect => effect.occurrence === lastChange.occurrence);
      expect(write).toMatchObject({stream:1,offset:length-4,length:4,span:lastChange.site});
      const call = runs.at(-1).reply.trace.calls.find(c =>
        c.name === 'platform_write' && c.outputStart === write.offset && c.outputEnd === length);
      expect(lastChange.id).toBe(call?.id);
      const invocation = await page.locator('#execution-output mark').last().getAttribute('data-invocation');
      expect(invocation).toBe(call ? String(call.id) : null);
      const appended = await edit(base+'f');
      expectGraphWork(appended[0].stream,'repair');
      for (const pane of appended) expect(pane.marks).toMatchObject([{start:length,end:length+4,text:'Zg=='}]);
      expect(appended[2].stream).toMatchObject({backend:'llvm',retained:true,previousRevision:extended[2].stream.revision});
      const shortened = await edit(base);
      for (const pane of shortened) {
        expect(pane.marks).toEqual([]);
        expect(pane.stream.stdoutRemoval).toMatchObject({start:length,end:length+4,preview:'Zg=='});
      }
      const removed = page.locator('#execution-output ~ .stdout-removal, #fast-output ~ .stdout-removal, #llvm-output ~ .stdout-removal');
      await expect(removed).toHaveText(Array(3).fill('4 bytes removed · "Zg=="'));
      await input.focus();
      await input.evaluate(el => el.setSelectionRange(3,4));
      await input.press('d');
      await expect(removed).toHaveCount(0);
    }
  });
}

test('Graph shows disjoint removals at their previous display coordinates', {tag:'@desktop-only'}, async ({page}, info) => {
  test.setTimeout(90000);
  await page.addInitScript(observeGraph);
  await page.goto('/playground/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#auto-execute').uncheck();
  page.once('dialog', dialog => dialog.accept('Removed writes'));
  await page.locator('#new-project').click();
  await expect(page.locator('#filename')).toHaveText('main.tower');
  const editor = page.getByRole('textbox', {name:'Tower source'});
  await editor.click();
  await editor.press('ControlOrMeta+a');
  await page.keyboard.insertText(await readFile(new URL('./disjoint_stdout.tower', import.meta.url), 'utf8'));
  await page.locator('#build-targets summary').click();
  await page.locator('#whole-program-temporal').check();
  await page.locator('#build-targets summary').click();

  const input = page.locator('#program-input');
  const pane = page.locator('#execution-output');
  const badges = page.locator('#execution-output ~ .stdout-removal');
  let previousId;
  async function run(label, stdin, display, mode, removals) {
    await input.fill(stdin);
    await page.locator('#execute').click();
    await page.waitForFunction(previous => window.graphReplies.at(-1)?.id > previous, previousId ?? -1);
    await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
    const reply = await page.evaluate(() => window.graphReplies.at(-1));
    expect(JSON.parse(await pane.getAttribute('data-stream'))).toEqual(reply.stream);
    expectGraphWork(reply.stream, mode);
    if (previousId !== undefined) expect(reply.stream.previousRevision).toBe(previousId);
    previousId = reply.id;
    expect(reply.stream.stdoutRemovals).toMatchObject(removals);
    expect(reply.stream.stdoutRemoval).toEqual(reply.stream.stdoutRemovals[0]);
    for (const removal of reply.stream.stdoutRemovals) {
      expect(removal.effects).toHaveLength(1);
      const [effect] = removal.effects;
      const previous = reply.stream.effectChanges.find(change => change.previousOccurrence === effect.occurrence);
      expect(effect).toMatchObject({start:removal.start,end:removal.end,stream:1,
        ordinal:previous.ordinal,site:previous.previousSpan});
    }
    for (const id of ['execution-output','fast-output','llvm-output']) {
      await expect(page.locator('#'+id)).toHaveJSProperty('textContent', display);
      const stream = JSON.parse(await page.locator('#'+id).getAttribute('data-stream'));
      expect(stream.stdoutRemovals).toMatchObject(removals);
    }
    const selected = await pane.evaluate(output => {
      const range = document.createRange();
      range.selectNodeContents(output);
      return range.toString();
    });
    expect(selected).toBe(display);
    const frame = await badges.evaluateAll(nodes => nodes.map(node => ({title:node.title, text:node.textContent})));
    await info.attach(label, {body:JSON.stringify({display, reply, frame}), contentType:'application/json'});
    if (label === 'shrink') {
      expect(reply.stream.effectChanges.map(change => [change.ordinal,change.previousOffset,change.previousLength]))
        .toEqual([[0,0,7],[3,9,7]]);
      expect(reply.stream.effects.map(write => [write.stream,write.offset,write.length]))
        .toEqual([[1,0,1],[1,1,1],[2,2,1],[1,3,1]]);
      expect(reply.stream.stdoutEdges).toEqual([]);
      await expect(pane.locator('mark')).toHaveCount(0);
      await info.attach('shrink-frame', {
        body:await page.locator('#interpreter-column').screenshot(), contentType:'image/png',
      });
    }
    expect(frame.map(row => row.title)).toEqual(removals.map(({start,end,displayStart,displayEnd}) =>
      `Previous stdout bytes [${start}, ${end})`+(displayStart !== start ? ` · Previous display bytes [${displayStart}, ${displayEnd})` : '')));
    for (const [i, removal] of removals.entries()) {
      const sample = removal.previewHex ? 'hex ' + removal.previewHex : JSON.stringify(removal.preview);
      expect(frame[i].text).toContain(sample + (removal.clipped ? '…' : ''));
      expect(frame[i].text).toContain(`[${removal.start}, ${removal.end})`);
    }
  }
  const wide = 'aé😀';
  const removed = [{start:1,end:7,displayStart:1,displayEnd:7,preview:'é😀',clipped:false},
    {start:9,end:15,displayStart:10,displayEnd:16,preview:'BCDEFG',clipped:false}];
  await run('initial',wide,wide+'|!ABCDEFG','fresh',[]);
  await run('shrink','a','a|!A','repair',removed);
  await run('unchanged','a','a|!A','noop',[]);
  await run('undo',wide,wide+'|!ABCDEFG','repair',[]);
  await run('shrink-again','a','a|!A','repair',removed);
  await input.focus();
  await input.evaluate(el => el.setSelectionRange(0,1));
  await input.press('a');
  await page.locator('#execute').click(); // This fixture has Auto execute disabled.
  await page.waitForFunction(id => window.graphReplies.at(-1)?.id > id,previousId);
  expectGraphWork(JSON.parse(await pane.getAttribute('data-stream')),'noop');
  previousId = JSON.parse(await pane.getAttribute('data-stream')).revision;
  await expect(badges).toHaveCount(0);
  await run('empty','','|!','repair',[{start:0,end:1,displayStart:0,displayEnd:1,preview:'a',clipped:false},
    {start:2,end:3,displayStart:3,displayEnd:4,preview:'A',clipped:false}]);
  await run('restore','é','é|!AB','repair',[]);
  await run('partial-scalar','a','a|!A','repair',[
    {start:1,end:2,displayStart:1,displayEnd:2,previewHex:'a9',clipped:false},
    {start:4,end:5,displayStart:5,displayEnd:6,preview:'B',clipped:false},
  ]);
  const long = 'a' + 'x'.repeat(31) + '🌊';
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  await run('grow',long,long+'|!'+alphabet,'repair',[]);
  await run('clipped','a','a|!A','repair',[
    {start:1,end:36,displayStart:1,displayEnd:36,preview:'x'.repeat(31),clipped:true},
    {start:38,end:73,displayStart:39,displayEnd:74,preview:alphabet.slice(1,33),clipped:true},
  ]);
  await run('unicode',wide,wide+'|!ABCDEFG','repair',[]);
  await run('continuation-bytes','aê😁','aê😁|!ABCDEFG','repair',[]);
  const stream = JSON.parse(await pane.getAttribute('data-stream'));
  expect(stream.stdoutEdges).toEqual([2,3,6,7]);
  await expect(pane.locator('mark.stdout-change')).toHaveText(['ê','😁']);
});

test('legacy stream-key requests render their single acknowledged removal', {tag:'@desktop-only'}, async ({page}) => {
  // Earlier clients send streamKey without a wholeProgramTemporal field.
  // Exercise that request shape against the installed execution workers.
  await page.addInitScript(() => {
    localStorage.setItem('tower-project-selected-v1','example:base64');
    const post = Worker.prototype.postMessage;
    Worker.prototype.postMessage = function (request, ...transfer) {
      if (request.wholeProgramTemporal === true) {
        request = {...request};
        delete request.wholeProgramTemporal;
      }
      return post.call(this,request,...transfer);
    };
  });
  await page.goto('/playground/');
  await expect(page.locator('#project-kind')).toHaveValue('example:base64');
  const pane = page.locator('#execution-output');
  await expect(page.locator('#execution-status')).toHaveText('Finished · backends match', {timeout:30000});
  await expect(pane).toHaveJSProperty('textContent','Y2F0ZG9neA==');
  await page.locator('#program-input').fill('cat');
  await expect(pane).toHaveJSProperty('textContent','Y2F0');
  await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
  const receipt = JSON.parse(await pane.getAttribute('data-stream'));
  expect(receipt).toMatchObject({retained:true,entered:0,reused:1,replayedStores:4,
    stdoutRemoval:{start:4,end:12,preview:'ZG9neA=='}});
  expect(receipt.stdoutRemovals).toBeUndefined();
  await expect(pane).toHaveAttribute('title', / · 8 bytes removed$/);
  for (const id of ['fast-output','llvm-output'])
    await expect(page.locator('#'+id)).toHaveAttribute('title', / · Stdout length 12 → 4 bytes$/);
  const badge = page.locator('#execution-output + .stdout-removal');
  await expect(badge).toHaveText('8 bytes removed · "ZG9neA=="');
  await expect(badge).toHaveAttribute('title','Previous stdout bytes [4, 12)');
});
