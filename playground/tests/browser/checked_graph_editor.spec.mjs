import {readFile} from 'node:fs/promises';
import {expect, test} from '@playwright/test';

const source = path => readFile(new URL(path, import.meta.url), 'utf8');
const parser = await source('../../../scaffolding/tests/whole_program_bulk_expression_fixture.tower');
const parity = await source('../../../scaffolding/tests/whole_program_parity_fixture.tower');
const rot13 = await source('./whole-program-rot13.tower');
const base64 = await source('../../../scaffolding/examples/base64/main.tower');
const writes = await source('./disjoint_stdout.tower');

function observe() {
  window.graphEdits = [];
  const post = Worker.prototype.postMessage;
  Worker.prototype.postMessage = function (message, ...args) {
    if (message.wholeProgramTemporal && message.backend === 'interpreter') {
      window.graphOwner = this;
      const {entry, id, graphTemporalVersion, displayedStreamId, stdin} = message;
      const terminal = ({data}) => {
        if (data.id !== id || (!data.error && data.result?.status !== 'done')) return;
        this.removeEventListener('message',terminal);
        window.graphEdits.push({entry,id,graphTemporalVersion,displayedStreamId,stdin,...data});
      };
      this.addEventListener('message',terminal);
    }
    return post.call(this,message,...args);
  };
}

async function blank(page, text) {
  await page.addInitScript(observe);
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#auto-execute').uncheck();
  page.once('dialog', dialog => dialog.accept('Checked stdin'));
  await page.locator('#new-project').click();
  await expect(page.locator('#filename')).toHaveText('main.tower');
  const editor = page.getByRole('textbox', {name:'Tower source'});
  await editor.click();
  await editor.press('ControlOrMeta+a');
  await page.keyboard.insertText(text);
  await page.locator('#build-targets summary').click();
  await page.locator('#whole-program-temporal').check();
  await page.locator('#build-targets summary').click();
}

async function edit(page, info, stdin, output, rejection = false) {
  const input = page.locator('#program-input'), pane = page.locator('#execution-output');
  const oldText = await pane.textContent();
  const before = await pane.getAttribute('data-stream');
  const previous = JSON.parse(before);
  const count = await page.evaluate(() => window.graphEdits.length);
  await input.fill(stdin);
  await page.locator('#execute').click();
  await page.waitForFunction(count => window.graphEdits.length > count,count);
  const reply = await page.evaluate(() => window.graphEdits.at(-1));
  await info.attach('Graph '+reply.id,{body:JSON.stringify(reply),contentType:'application/json'});
  expect(reply.entry).toBe('main.tower');
  expect(reply.stdin).toBe(stdin);
  if (previous) expect(reply.displayedStreamId).toBe(previous.revision);
  await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','false');
  // Fast and LLVM execute this input independently through the ordinary worker paths.
  for (const id of ['fast-output','llvm-output'])
    await expect(page.locator('#'+id)).toHaveJSProperty('textContent',output);
  if (rejection) {
    expect(reply.error).toContain('Temporal repair requires a new control path');
    expect(reply.result).toBeUndefined();
    expect(reply.graphInputRejected.acceptedRevision).toBe(previous.revision);
    await expect(pane).toHaveAttribute('data-stream',before);
    await expect(pane).toHaveJSProperty('textContent',oldText);
    await expect(page.locator('#execution-error')).toContainText('displaying Graph revision '+previous.revision);
    return reply;
  }
  expect(reply.result?.output,reply.error).toBe(output);
  if (previous) expect(reply.stream.previousRevision).toBe(previous.revision);
  await expect(pane).toHaveJSProperty('textContent',output);
  expect(JSON.parse(await pane.getAttribute('data-stream'))).toEqual(reply.stream);
  return reply;
}

async function checked(page,reply) {
  expect(reply.graphTemporalVersion).toBe(2);
  const {opcodeReceipt:r,stream} = reply;
  expect(r).toMatchObject({version:2,backend:'graph',input:reply.id,revision:stream.sourceRevision});
  expect(stream).toMatchObject({version:2,newSteps:r.reexecuted,reusedSteps:r.reused,
    recorderDispatches:r.recorderDispatches,recorderRowsChecked:r.recorderRowsChecked});
  for (const c of stream.outputChanges) {
    const write = r.writes.find(w => w.occurrence === c.occurrence);
    expect(write).toMatchObject({stream:1,span:c.site});
    expect(write.offset).toBeLessThanOrEqual(c.outputStart);
    expect(c.outputEnd).toBeLessThanOrEqual(write.offset+write.length);
  }
  const coordinates = span => span.start+'-'+span.end;
  const rows = reply.trace.rows.map(row => row.span).filter(s => s?.file === reply.entry && s.start < s.end);
  const painted = await page.getByRole('textbox',{name:'Tower source'}).evaluate(el => {
    const view = el.cmView.rootView.view;
    const ranges = [];
    for (const decorations of view.state.facet(view.constructor.decorations)) {
      if (typeof decorations === 'function') continue;
      for (const mark = decorations.iter(); mark.value; mark.next()) {
        const {attributes} = mark.value.spec;
        if (attributes?.['data-trace-start']) ranges.push(attributes['data-trace-start']+'-'+attributes['data-trace-end']);
      }
    }
    return ranges;
  });
  expect(new Set(painted)).toEqual(new Set(rows.map(coordinates)));
  // The fixtures write ASCII. UTF-8 byte coordinates also index the pane's text.
  await expect(page.locator('#execution-output mark')).toHaveText(stream.outputChanges.map(change =>
    reply.result.output.slice(change.outputStart,change.outputEnd)));
}

// Read the prepared ticket on the editor's own worker before the next edit
// acknowledges display. Join dispatch IDs and operand slices to checked rows.
async function occurrences(page,info,reply) {
  const {rows,edges,dispatches} = await page.evaluate(async ({revision,input,occurrences,operandEdges,reexecuted}) => {
    const worker = window.graphOwner;
    const read = (table,first,count) => new Promise((resolve,reject) => {
      const page = ({data}) => {
        if (data.id !== 0) return;
        worker.removeEventListener('message',page);
        if (data.error) reject(Error(data.error));
        else resolve(data.opcodePage.items);
      };
      worker.addEventListener('message',page);
      worker.postMessage({command:'inspectGraphOpcodes',id:0,sourceRevision:revision,displayedStreamId:input,table,first,count});
    });
    const table = async (name,size,limit) => {
      const items = [];
      for (let first = 0; first < size; first += limit) items.push(...await read(name,first,limit));
      return items;
    };
    return {rows:await table('rows',occurrences,128),edges:await table('edges',operandEdges,512),
      dispatches:await table('dispatches',reexecuted,512)};
  },reply.opcodeReceipt);
  expect(rows).toHaveLength(reply.opcodeReceipt.occurrences);
  expect(edges).toHaveLength(reply.opcodeReceipt.operandEdges);
  expect(dispatches).toHaveLength(reply.stream.newSteps);
  const work = dispatches.map(id => {
    const row = rows[id-1];
    expect(row).toMatchObject({id,recorder:false});
    const inputs = edges.slice(row.firstEdge,row.firstEdge+row.edgeCount);
    for (const edge of inputs) expect(edge.consumer).toBe(id);
    return {row,caller:rows[row.invocation-1]?.source,inputs};
  });
  await info.attach('Dispatched occurrences '+reply.id,{body:JSON.stringify(work),contentType:'application/json'});
  return work;
}

test('blank editor repairs only the affected bulk expression subtree', {tag:'@desktop-only'}, async ({page},info) => {
  test.setTimeout(90000);
  await blank(page,parser);
  const cold = await edit(page,info,'(2+3)*(7-4)','15\n');
  await checked(page,cold);
  const left = await edit(page,info,'(2+8)*(7-4)','30\n');
  function dispatched(reply) {
    return reply.trace.rows.map(row => reply.trace.calls[row.invocation-1].name);
  }
  expect(dispatched(left)).toContain('evaluate_left');
  expect(dispatched(left)).not.toContain('evaluate_right');
  expect(dispatched(left)).toContain('evaluate_product');
  await checked(page,left);
  const leftWork = await occurrences(page,info,left);
  const right = await edit(page,info,'(2+8)*(7-2)','50\n');
  await checked(page,right);
  const rightWork = await occurrences(page,info,right);
  for (const [body,changed,reused] of [['evaluate_left',leftWork,rightWork],['evaluate_right',rightWork,leftWork]]) {
    const start = parser.indexOf('return ',parser.indexOf('fn '+body));
    const end = parser.indexOf(';',start)+1;
    const evaluated = work => work.filter(({row:{source}}) => source?.file === 'main.tower' && start <= source.start && source.end <= end);
    expect(evaluated(changed).length).toBeGreaterThan(0);
    expect(evaluated(reused)).toEqual([]);
  }
  expect(dispatched(right)).toContain('evaluate_right');
  expect(dispatched(right)).not.toContain('evaluate_left');
  const same = await edit(page,info,'(2+8)*(7-2)','50\n');
  await checked(page,same);
  expect(same.stream.newSteps).toBe(0);
  expect(same.trace.rows).toEqual([]);
  expect(same.stream.outputChanges).toEqual([]);
  await expect(page.locator('.tw-executed,#execution-output mark')).toHaveCount(0);

  const toggle = page.locator('#whole-program-temporal'), targets = page.locator('#build-targets summary');
  await targets.click();
  await toggle.uncheck();
  await targets.click();
  await page.locator('#program-input').fill('(2+3)*(7-4)');
  await page.locator('#execute').click();
  await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
  const pane = page.locator('#execution-output');
  await expect(pane).toHaveText('15');
  expect(await pane.getAttribute('data-stream')).toBeNull();
  await targets.click();
  await toggle.check();
  await targets.click();
  const restarted = await edit(page,info,'(2+3)*(7-4)','15\n');
  expect(restarted.stream.executionMode).toBe('fresh');
  await checked(page,restarted);
});

for (const [name, program, edits] of [
  ['parity',parity,[['3','1',[0,1]],['5','1',[]],['4','0',[0,1]]]],
  ['ROT13',rot13,[['cat','png',[0,1,1,2,2,3]],['bat','ong',[0,1]],['bit','ovg',[1,2]],['big','ovt',[2,3]],
    ['bigs','ovtf','control'],['big','ovt',[]]]],
  ['Base64',base64,[['catdogx','Y2F0ZG9neA==',[0,4,4,8,8,12]],['batdogx','YmF0ZG9neA==',[1,2]],
    ['batdigx','YmF0ZGlneA==',[6,7]],['batdige','YmF0ZGlnZQ==',[8,10]],['bat','YmF0','control'],['batdige','YmF0ZGlnZQ==',[]]]],
  ['renamed Base64 helper',base64.replaceAll('encode_group','encode_three'),[['cat','Y2F0',[0,4]],['car','Y2Fy',[3,4]]]],
  ['write extents',writes,[['abc','abc|!ABC',[0,3,3,4,5,8]],['a','a|!A',[]],['','|!',[]],['abc','abc|!ABC',[0,3,5,8]]]],
]) test('blank editor checked '+name,{tag:'@desktop-only'},async ({page},info) => {
  test.setTimeout(90000);
  await blank(page,program);
  for (const [stdin,output,edges] of edits) {
    const reply = await edit(page,info,stdin,output,edges === 'control');
    if (edges === 'control') continue;
    await checked(page,reply);
    expect(reply.stream.stdoutEdges).toEqual(edges);
    if (name === 'parity' && stdin === '5') {
      await occurrences(page,info,reply);
      const called = reply.trace.rows.map(row => reply.trace.calls[row.invocation-1].name);
      expect(called).toContain('parity');
      expect(called).not.toContain('format_parity');
      expect(reply.stream.outputChanges).toEqual([]);
    }
    if (name === 'write extents' && stdin === 'a') {
      const removed = reply.stream.stdoutRemovals;
      expect(removed.map(r => [r.start,r.end,r.preview])).toEqual([[1,3,'bc'],[6,8,'BC']]);
      for (const r of removed) expect(r.effects[0]).toMatchObject({stream:1,occurrence:expect.any(Number)});
      await expect(page.locator('#execution-output ~ .stdout-removal')).toHaveCount(2);
    }
  }
});

// The input and the pane are unchanged. Require a new worker receipt for the
// actual keyboard event, including its guest and recorder counts.
test('retyping an identical byte reaches the checked worker', {tag:'@desktop-only'}, async ({page},info) => {
  await blank(page,parity);
  const cold = await edit(page,info,'3','1');
  await page.locator('#auto-execute').check();
  await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','false');
  const input = page.locator('#program-input');
  await input.focus();
  await input.evaluate(el => el.setSelectionRange(0,1));
  await input.press('3');
  await page.waitForFunction(id => window.graphEdits.at(-1)?.id > id,cold.id);
  await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','false');
  const same = await page.evaluate(() => window.graphEdits.at(-1));
  await checked(page,same);
  expect(same.stream).toMatchObject({executionMode:'noop',newSteps:0,changedInputBytes:0});
  expect(same.trace.rows).toEqual([]);
  await info.attach('same-key receipt',{body:JSON.stringify(same),contentType:'application/json'});
});

test('cancel and late delivery keep the last displayed Graph history', {tag:'@desktop-only'}, async ({page},info) => {
  await page.addInitScript(() => {
    window.Worker = class extends Worker {
      constructor(...args) {
        super(...args);
        this.addEventListener('message',event => {
          if (!window.holdGraph || !event.data.opcodeReceipt) return;
          event.stopImmediatePropagation();
          window.holdGraph = false;
          window.releaseGraph = () => this.dispatchEvent(new MessageEvent('message',{data:event.data}));
        });
      }
    };
  });
  await blank(page,parser);
  const cold = await edit(page,info,'(2+3)*(7-4)','15\n');
  await page.evaluate(() => {window.holdGraph = true;});
  await page.locator('#program-input').fill('(2+8)*(7-4)');
  await page.locator('#execute').click();
  await page.waitForFunction(() => typeof window.releaseGraph === 'function');
  await page.locator('#cancel-execution').click();
  const right = await edit(page,info,'(2+3)*(7-2)','25\n');
  await checked(page,right);
  expect(right.stream.previousRevision).toBe(cold.id);
  expect(right.trace.calls.map(call => call.name)).not.toContain('evaluate_left');
  await page.evaluate(() => window.releaseGraph());
  await expect(page.locator('#execution-output')).toHaveText('25');
  expect(JSON.parse(await page.locator('#execution-output').getAttribute('data-stream'))).toEqual(right.stream);
  await checked(page,right);
});
