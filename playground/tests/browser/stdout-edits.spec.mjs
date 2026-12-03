import {test, expect} from './worker-lifecycle.mjs';

// Delay one real terminal event on its way from Graph to the page. Release it
// through the same worker's event listeners after the request has retired.
function observeGraph() {
  window.graphReplies = [];
  window.Worker = class extends Worker {
    constructor(...args) {
      super(...args);
      this.addEventListener('message', event => {
        const {id, backend, result, trace, stream} = event.data;
        if (backend !== 'interpreter' || !stream || result?.status !== 'done') return;
        if (window.holdGraph) {
          window.holdGraph = false;
          event.stopImmediatePropagation();
          window.delayedGraph = {id, stream, release:() => this.dispatchEvent(new MessageEvent('message',{data:event.data}))};
        } else {
          window.graphReplies.push({id, trace, stream});
        }
      });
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
        invocation:Number(node.dataset.invocation),title:node.title});
      cursor = end;
    }
    return {id, text:pane.textContent, html:pane.innerHTML, marks, stream:JSON.parse(pane.getAttribute('data-stream'))};
  });
}

for (const profile of ['bundled','standard']) {
  test(profile + ' automatic stdin edits retain only changed Graph stdout bytes', async ({page}, info) => {
    test.setTimeout(90000);
    if (profile === 'standard') await page.addInitScript(() => sessionStorage.setItem('tower.compiler-isolation-attempt','1'));
    await page.addInitScript(observeGraph);
    await page.goto('/');
    const input = page.locator('#program-input'), status = page.locator('#execution-status');
    await page.selectOption('#project-kind','example:base64');
    await expect(page.locator('#auto-execute')).toBeChecked();
    expect(await page.evaluate(() => crossOriginIsolated)).toBe(profile === 'bundled');
    const runs = [];
    async function observe(text) {
      const expected = Buffer.from(text).toString('base64');
      await expect(page.locator('#execution-output')).toHaveJSProperty('textContent',expected);
      await expect(status).toHaveText('Finished · backends match');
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
      const [graph,...others] = panes;
      for (const pane of others) {
        expect(pane.marks).toEqual([]);
        expect(pane.stream).toBeNull();
      }
      expect(graph.marks.map(({start,end}) => [start,end])).toEqual(changes);
      expect(graph.stream.outputChanges.map(({outputStart,outputEnd}) => [outputStart,outputEnd])).toEqual(changes);
      expect(graph.stream.stdoutEdges).toEqual(changes.flat());
      for (const [i,mark] of graph.marks.entries()) {
        const change = graph.stream.outputChanges[i];
        const call = reply.trace.calls.find(call => call.id === mark.invocation);
        expect(call).toMatchObject({id:change.id,name:'platform_write',site:change.site});
        expect(call.outputStart).toBeLessThanOrEqual(mark.start);
        expect(call.outputEnd).toBeGreaterThanOrEqual(mark.end);
        expect(mark.title).toContain(call.site.file + ' bytes [' + call.site.start + ', ' + call.site.end + ')');
      }
    }
    if (profile === 'bundled') {
      expect(accepted[0].stream).toMatchObject({retained:true,previousBytes:4,stdoutEdges:[4,8]});
      expect(accepted[0].marks.map(mark => mark.text)).toEqual(['ZG9n']);
    } else {
      expect(accepted[0].stream.retained).toBe(false);
      expect(accepted[0].marks.map(mark => mark.text)).toEqual(['Y2F0','ZG9n']);
    }
    expect(runs[2].panes[0].marks[0].text).toBe('Hd');
    expect(runs[5].reply.trace.calls.filter(call => call.name === 'platform_read')).toHaveLength(1);
    expect(runs[5].panes[0].stream.outputCalls).toHaveLength(0);
    expect(held.stream.outputChanges.length).toBeGreaterThan(0);
    if (profile === 'bundled') {
      // Cross the source-trace budget and change a write beyond its last call.
      const base = 'catdoge'.repeat(30);
      const extended = await edit(base);
      const length = Buffer.byteLength(base) / 3 * 4;
      expect(runs.at(-1).reply.trace.omitted).toBeGreaterThan(0);
      const lastChange = extended[0].stream.outputChanges.at(-1);
      expect(lastChange).toMatchObject({outputEnd:length,site:{file:'main.tower',origin:'source'}});
      expect(lastChange.id).toBeUndefined();
      const appended = await edit(base+'f');
      expect(appended[0].stream).toMatchObject({executionMode:'repair',rewindInputOffset:Buffer.byteLength(base)});
      expect(appended[0].marks).toMatchObject([{start:length,end:length+4,text:'Zg=='}]);
      const shortened = await edit(base);
      expect(shortened[0].marks).toEqual([]);
      expect(shortened[0].stream.stdoutRemoval).toMatchObject({start:length,end:length+4,preview:'Zg=='});
      const removed = page.locator('#interpreter-column .stdout-removal');
      await expect(removed).toHaveText('4 bytes removed · "Zg=="');
      await input.focus();
      await input.evaluate(el => el.setSelectionRange(3,4));
      await input.press('d');
      await expect(removed).toHaveCount(0);
    }
  });
}
