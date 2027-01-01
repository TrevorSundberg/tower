import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {expect, test} from './failure-diagnostics.mjs';
import {downloadedProject, expectGraphWork, expectBackendReceipts, expectMatchedOutput, openManualEditor} from './project-helpers.mjs';

test.describe.configure({mode:'parallel'});

const source = path => readFile(new URL(path, import.meta.url), 'utf8');
const parser = await source('../../../scaffolding/tests/whole_program_bulk_expression_fixture.tower');
const parity = await source('../../../scaffolding/tests/whole_program_parity_fixture.tower');
const digest = await source('../../../scaffolding/tests/whole_program_digest_fixture.tower');
const rolling = await source('../../../scaffolding/tests/whole_program_rolling_hash_fixture.tower');
const bulkHash = await source('../../../scaffolding/tests/whole_program_bulk_hash_fixture.tower');
const rot13 = await source('./whole-program-rot13.tower');
const base64 = await source('../../../scaffolding/examples/base64/main.tower');
const writes = await source('./disjoint_stdout.tower');
const truncated = await source('./truncated_utf8.tower');

function observe() {
  window.graphEdits = [];
  const owners = new WeakMap();
  const post = Worker.prototype.postMessage;
  Worker.prototype.postMessage = function (message, ...args) {
    if (message.wholeProgramTemporal && message.backend === 'interpreter') {
      window.graphOwner = this;
      const {id, graphTemporalVersion, displayedStreamId, streamKey, stdinReplacement:edit} = message;
      if (!owners.has(this)) owners.set(this,new Map());
      const revisions = owners.get(this);
      const previous = revisions.get(displayedStreamId);
      const repair = message.command === 'repairInput';
      const matches = previous && previous.streamKey === streamKey &&
        previous.opcodeReceipt.revision === message.sourceRevision;
      const program = repair ? (matches ? previous : {}) : message;
      const {entry,pointerBytes,optimize,comments} = program;
      const source = repair ? program.source : message.files?.find(file => file.path === entry)?.text;
      let stdin = message.stdin;
      if (repair && matches && edit && stdin === undefined && edit.base === displayedStreamId) {
        const bytes = new TextEncoder().encode(previous.stdin);
        if (edit.offset >= 0 && edit.removed >= 0 && edit.offset + edit.removed <= bytes.length) {
          const decode = new TextDecoder('utf-8',{fatal:true});
          stdin = decode.decode(bytes.subarray(0,edit.offset)) + edit.text +
            decode.decode(bytes.subarray(edit.offset + edit.removed));
        }
      }
      const terminal = ({data}) => {
        if (data.id !== id || (!data.error && !['done','error'].includes(data.result?.status))) return;
        this.removeEventListener('message',terminal);
        const reply = {entry,id,graphTemporalVersion,displayedStreamId,stdin,streamKey,source,pointerBytes,optimize,comments,
          command:message.command,sourceRevision:message.sourceRevision,stdinReplacement:edit,...data};
        window.graphEdits.push(reply);
        if (data.result?.status === 'done' && data.opcodeReceipt) revisions.set(id,reply);
      };
      this.addEventListener('message',terminal);
    }
    return post.call(this,message,...args);
  };
}

async function blank(page, text) {
  await openCheckedEditor(page);
  await newCheckedProject(page,text);
}

async function openCheckedEditor(page) {
  await page.addInitScript(observe);
  await openManualEditor(page);
}

async function newCheckedProject(page,text,name = 'Checked stdin') {
  await page.locator('#auto-execute').uncheck();
  page.once('dialog', dialog => dialog.accept(name));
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

async function edit(page, info, stdin, output, {entry = 'main.tower', error} = {}) {
  const input = page.locator('#program-input'), pane = page.locator('#execution-output');
  const oldText = await pane.textContent();
  const fast = page.locator('#fast-output');
  const priorFastStream = error ? await fast.getAttribute('data-stream') : undefined;
  const priorFastText = error ? await fast.textContent() : undefined;
  const before = await pane.getAttribute('data-stream');
  const previous = JSON.parse(before);
  const count = await page.evaluate(() => window.graphEdits.length);
  await input.fill(stdin);
  await page.locator('#execute').click();
  await page.waitForFunction(count => window.graphEdits.length > count,count);
  const reply = await page.evaluate(() => window.graphEdits.at(-1));
  await info.attach('Graph '+reply.id,{body:JSON.stringify(reply),contentType:'application/json'});
  expect(reply.entry).toBe(entry);
  expect(reply.stdin).toBe(stdin);
  if (previous) expect(reply.displayedStreamId).toBe(previous.revision);
  if (error) {
    await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','false');
    await expect(page.locator('#llvm-output')).toHaveJSProperty('textContent',output);
    await expect(fast).toHaveAttribute('data-stream',priorFastStream);
    await expect(fast).toHaveJSProperty('textContent',priorFastText);
    await expect(page.locator('#fast-error')).toContainText(error);
    await expect(page.locator('#fast-error')).toContainText('displaying Fast revision '+JSON.parse(priorFastStream).revision);
    expect(reply.error).toContain(error);
    expect(reply.result).toBeUndefined();
    expect(reply.graphInputRejected.acceptedRevision).toBe(previous.revision);
    await expect(pane).toHaveAttribute('data-stream',before);
    await expect(pane).toHaveJSProperty('textContent',oldText);
    await expect(page.locator('#execution-error')).toContainText('displaying Graph revision '+previous.revision);
    return reply;
  }
  // The Graph reply can arrive while LLVM is still compiling the first run.
  await expectMatchedOutput(page,output,'Finished · backends match',30000);
  await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','false');
  expect(reply.result?.output,reply.error).toBe(output);
  if (previous) expect(reply.stream.previousRevision).toBe(previous.revision);
  expect(JSON.parse(await pane.getAttribute('data-stream'))).toEqual(reply.stream);
  return reply;
}

async function checked(page,reply,{displayedMarks} = {}) {
  expect(reply.graphTemporalVersion).toBe(2);
  const {opcodeReceipt:r,stream} = reply;
  expect(r).toMatchObject({version:2,backend:'graph',input:reply.id,revision:stream.sourceRevision});
  expect(stream).toMatchObject({version:2,newSteps:r.reexecuted,reusedSteps:r.reused,
    recorderDispatches:r.recorderDispatches,recorderRowsChecked:r.recorderRowsChecked});
  const changes = stream.outputChanges.map(change => ({change,write:r.writes.find(w => w.occurrence === change.occurrence)}));
  expect(changes.map(({write}) => write)).toMatchObject(changes.map(({change}) => ({stream:change.stream ?? 1,span:change.site})));
  expect(changes.filter(({change,write}) => !(write.offset <= change.outputStart && change.outputEnd <= write.offset+write.length))).toEqual([]);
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
  await expect(page.locator('#execution-output mark')).toHaveText(displayedMarks ?? stream.outputChanges.map(change =>
    reply.result.output.slice(change.outputStart,change.outputEnd)));
}

async function checkTruncatedMarks(page,reply) {
  // The first Graph reply can arrive while Fast and Wasm are still compiling.
  // All these inputs render identically, so text alone cannot identify the base.
  await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','false');
  for (const selector of ['#execution-output','#fast-output','#llvm-output']) {
    const pane = page.locator(selector);
    const paneStream = JSON.parse(await pane.getAttribute('data-stream'));
    expect(paneStream.revision,selector).toBe(reply.id);
    expect(paneStream.previousRevision,selector).toBe(reply.stream.previousRevision);
    expect(paneStream.stdoutEdges,selector).toEqual(reply.stream.stdoutEdges);
    const marks = pane.locator('mark');
    if (reply.stream.outputChanges.length !== 4) {
      await expect(marks).toHaveText(reply.stream.outputChanges.length ? ['�','|','�'] : []);
      continue;
    }
    expect(paneStream.outputChanges.map(({outputStart,outputEnd,textStart,textEnd}) =>
      [outputStart,outputEnd,textStart,textEnd]),selector)
      .toEqual([[0,1,0,1],[2,3,0,1],[4,5,2,3],[6,7,2,3]]);
    await expect(marks).toHaveText(['�','�']);
    await expect(marks.nth(0)).toHaveClass(/stdout-change/);
    await expect(marks.nth(0)).not.toHaveClass(/stderr-change/);
    await expect(marks.nth(1)).toHaveClass(/stderr-change/);
    await expect(marks.nth(1)).not.toHaveClass(/stdout-change/);
    await expect(marks.nth(0)).toHaveAttribute('data-occurrence',
      String(paneStream.outputChanges[0].occurrence));
    await expect(marks.nth(1)).toHaveAttribute('data-occurrence',
      String(paneStream.outputChanges[2].occurrence));
    expect((await marks.nth(0).getAttribute('title')).split('\n')).toHaveLength(1);
    expect((await marks.nth(1).getAttribute('title')).split('\n')).toHaveLength(1);
  }
}

// Read the prepared ticket on the editor's own worker before the next edit
// acknowledges display. Join dispatch IDs and operand slices to checked rows.
async function opcodeTables(page,{revision,input,reexecuted},occurrences = 0,operandEdges = 0) {
  return page.evaluate(async ({revision,input,occurrences,operandEdges,reexecuted}) => {
    const worker = window.graphOwner;
    const read = (table,first,count) => new Promise((resolve,reject) => {
      const page = ({data}) => {
        if (data.id !== 0) return;
        worker.removeEventListener('message',page);
        if (data.error) reject(Error(data.error));
        else {
          const result = data.opcodePage;
          if (result?.version !== 2 || result.sourceRevision !== revision || result.displayedStreamId !== input ||
              result.table !== table || result.first !== first) reject(Error('Unexpected displayed opcode page'));
          else resolve(result.items);
        }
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
      dispatches:reexecuted ? await table('dispatches',reexecuted,512) : await read('dispatches',0,1)};
  },{revision,input,reexecuted,occurrences,operandEdges});
}

async function occurrences(page,info,reply) {
  const r = reply.opcodeReceipt;
  const {rows,edges,dispatches} = await opcodeTables(page,r,r.idRange,r.operandEdges);

  expect(rows).toHaveLength(reply.opcodeReceipt.idRange);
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

test('Fast repairs the rolling hash across EOF, a top-level return and bulk digest with a trailing newline',{tag:'@desktop-only'},async ({page},info) => {
  await openCheckedEditor(page);
  await test.step('rolling hash',async () => {
    await newCheckedProject(page,digest,'Rolling hash');
    const pane = page.locator('#fast-output');
    const stepsByInput = new Map();
    let previousRevision;
    let previousStdin;
    for (const [stdin, stdout] of [['AB','51\n'], ['AX','49\n'], ['AB','51\n'], ['ABC','50\n'],
      ['A','49\n'], ['ABCD','50\n'], ['',''], ['A','49\n'], ['AB','51\n'], ['AB','51\n']]) {
      await page.locator('#program-input').fill(stdin);
      const count = await page.evaluate(() => window.graphEdits.length);
      await page.locator('#execute').click();
      await page.waitForFunction(count => window.graphEdits.length > count, count);
      const revision = await page.evaluate(() => window.graphEdits.at(-1).id);
      const receipt = () => pane.evaluate(el => JSON.parse(el.getAttribute('data-stream')));
      await expect.poll(async () => (await receipt())?.revision).toBe(revision);
      await expect(pane).toHaveJSProperty('textContent', stdout);
      const stream = await receipt();
      if (previousRevision !== undefined) {
        expect(stream).toMatchObject({previousRevision, retained:true});
        expect(stream.executionMode).toBe(stdin === previousStdin ? 'noop' : 'repair');
      }
      const activeSteps = stream.newSteps + stream.reusedSteps;
      if (stepsByInput.has(stdin)) expect(activeSteps).toBe(stepsByInput.get(stdin));
      else stepsByInput.set(stdin, activeSteps);
      previousRevision = revision;
      previousStdin = stdin;
    }
  });

  await test.step('a top-level return retires and restores the printed digest',async () => {
    await newCheckedProject(page,bulkHash,'Top-level return');
    for (const [input,output,mark,removed] of [
      ['','','',false], ['A','65\n','65\n',false], ['','','',true],
      ['A','65\n','65\n',false], ['B','66\n','6',false], ['B','66\n','',false],
    ]) {
      const reply = await edit(page,info,input,output);
      await expectBackendReceipts(page);
      for (const id of ['execution-output','fast-output','llvm-output']) {
        const pane = page.locator('#'+id);
        await expect(pane.locator('mark.stdout-change')).toHaveText(mark ? [mark] : []);
        const removal = page.locator('#'+id+' ~ .stdout-removal');
        if (removed) await expect(removal).toHaveAttribute('title','Previous stdout bytes [0, 3)');
        else await expect(removal).toHaveCount(0);
      }
      if (input === 'B' && !mark) {
        expect(reply.stream.newSteps).toBe(0);
        expect(reply.trace.rows).toHaveLength(0);
      }
    }
  });

  await test.step('bulk digest with a trailing newline repairs every temporal backend',async () => {
    await newCheckedProject(page,bulkHash,'Trailing newline');
    const original = '8geernjnjnjn2jnjjjjjjjjnjknknmooo\n';
    const extended = '8geernjnjnjn2jnjjjjjjjjnjknknmooxx\n';
    const first = await edit(page,info,original,'153\n');
    await expectBackendReceipts(page);
    expect(first.stream.executionMode).toBe('fresh');
    await checked(page,first);

    for (const [input,output,mark] of [
      [original.slice(0,-1),'143\n','4'],
      [original,'153\n','5'],
      [extended,'122\n','22'],
      [extended,'122\n',''],
    ]) {
      const reply = await edit(page,info,input,output);
      await expectBackendReceipts(page);
      await checked(page,reply);
      if (mark) {
        expect(reply.stream).toMatchObject({executionMode:'repair',retained:true});
        expect(reply.stream.outputChanges.map(({outputStart,outputEnd}) => [outputStart,outputEnd]))
          .toEqual([[1,1+mark.length]]);
      } else {
        expect(reply.stream).toMatchObject({executionMode:'noop',newSteps:0,outputChanges:[]});
        expect(reply.trace.rows).toHaveLength(0);
      }
      for (const id of ['execution-output','fast-output','llvm-output']) {
        const pane = page.locator('#'+id);
        await expect(pane).toHaveJSProperty('textContent',output);
        await expect(pane.locator('mark.stdout-change')).toHaveText(mark ? [mark] : []);
        await expect(page.locator('#'+id+' ~ .stdout-removal')).toHaveCount(0);
      }
    }
  });
});

test('blank editor repairs only the affected bulk expression subtree', {tag:'@desktop-only'}, async ({page},info) => {
  await page.addInitScript(() => {
    window.Worker = class extends Worker {
      constructor(...args) {
        super(...args);
        this.addEventListener('message',event => {
          if (!window.holdGraph || this !== window.graphOwner || !event.data.opcodeReceipt) return;
          event.stopImmediatePropagation();
          window.holdGraph = false;
          window.releaseGraph = () => this.dispatchEvent(new MessageEvent('message',{data:event.data}));
        });
      }
    };
  });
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
  await test.step('a cancelled left edit cannot replace the subsequent right edit', async () => {
    await page.evaluate(() => {window.holdGraph = true;});
    await page.locator('#program-input').fill('(2+8)*(7-4)');
    await page.locator('#execute').click();
    await page.waitForFunction(() => typeof window.releaseGraph === 'function');
    expect(JSON.parse(await page.locator('#execution-output').getAttribute('data-stream')).revision).toBe(restarted.id);
    await page.locator('#cancel-execution').click();
    const right = await edit(page,info,'(2+3)*(7-2)','25\n');
    await checked(page,right);
    expect(right.stream.previousRevision).toBe(restarted.id);
    expect(dispatched(right)).not.toContain('evaluate_left');
    expect(right.trace.calls.map(call => call.name)).not.toContain('evaluate_left');
    await page.evaluate(() => window.releaseGraph());
    await expect(page.locator('#execution-output')).toHaveText('25');
    expect(JSON.parse(await page.locator('#execution-output').getAttribute('data-stream'))).toEqual(right.stream);
    await checked(page,right);
  });
});

const filterCases = [
  ['parity',parity,[['3','1',[0,1]],['5','1',[]],['4','0',[0,1]]]],
  ['rolling hash',rolling,[['','',[]],['a','v',[0,1]],['','',[],[[0,1]]],['','',[]],['abc',"v'W",[0,1,1,2,2,3]],
    ['a','v',[],[[1,2],[2,3]]],['abc',"v'W",[1,2,2,3]]]],
  ['ROT13',rot13,[['cat','png',[0,1,1,2,2,3]],['bat','ong',[0,1]],['bit','ovg',[1,2]],['big','ovt',[2,3]],
    ['bigs','ovtf',[3,4]],['big','ovt',[],[[3,4]]],['big','ovt',[]]]],
  ['renamed Base64 helper',base64.replaceAll('encode_group','encode_three'),[['cat','Y2F0',[0,4]],['car','Y2Fy',[3,4]]]],
  ['write extents',writes,[['abc','abc|!ABC',[0,3,3,4,5,8]],['a','a|!A',[]],['','|!',[]],['abc','abc|!ABC',[0,3,5,8]]]],
];

test('blank editor checked filters in separate projects',{tag:'@desktop-only'},async ({page},info) => {
  await openCheckedEditor(page);
  for (const [name,program,edits] of filterCases) await test.step(name,async () => {
    await newCheckedProject(page,program,name);
    await checkFilter(page,info,name,edits);
  });
});

async function checkFilter(page,info,name,edits) {
  let previous;
  const writesByInput = new Map();
  const retiredIds = new Set();
  for (const [stdin,output,edges,retired] of edits) {
    const reply = await edit(page,info,stdin,output);
    if (!previous) expect(reply.stream.executionMode).toBe('fresh');
    await checked(page,reply);
    expect(reply.stream.stdoutEdges).toEqual(edges);
    const writes = reply.opcodeReceipt.writes;
    // Re-execution may recreate an effect that a shorter run removed.
    // A surviving write keeps its ID. A reclaimed ID must stay free.
    if (writesByInput.has(stdin)) {
      const earlier = writesByInput.get(stdin);
      expect(writes).toHaveLength(earlier.length);
      const reclaimed = earlier.some(write => retiredIds.has(write.occurrence));
      const rows = reclaimed ? (await opcodeTables(page,reply.opcodeReceipt,reply.opcodeReceipt.idRange)).rows : [];
      expect(writes).toEqual(earlier.map((write,i) =>
        retiredIds.has(write.occurrence) ? {...write,occurrence:writes[i].occurrence} : write));
      const recreated = earlier.map(({occurrence,span},i) => ({old:occurrence,id:writes[i].occurrence,span}))
        .filter(({old}) => retiredIds.has(old));
      expect(recreated.filter(({old,id}) => !(id > old))).toEqual([]);
      expect(recreated.map(({old}) => rows[old-1])).toMatchObject(recreated.map(() => ({free:true,active:false})));
      expect(recreated.map(({id}) => rows[id-1])).toMatchObject(recreated.map(({id,span}) => ({id,active:true,source:span})));
    }
    expect(writes.filter(write => retiredIds.has(write.occurrence))).toEqual([]);
    writesByInput.set(stdin,writes);
    if (retired) {
      const oldWrites = previous.opcodeReceipt.writes;
      expect(writes).toEqual(oldWrites.slice(0,oldWrites.length-retired.length));
      const effects = oldWrites.slice(-retired.length).map(write => ({
        start:write.offset,end:write.offset+write.length,stream:1,occurrence:write.occurrence,site:write.span,
      }));
      for (const effect of effects) retiredIds.add(effect.occurrence);
      expect(effects.map(effect => [effect.start,effect.end])).toEqual(retired);
      const start = effects[0].start, end = effects.at(-1).end;
      const preview = previous.result.output.slice(start,end);
      expect(reply.stream.stdoutRemovals).toMatchObject([{start,end,preview,effects}]);
      for (const id of ['execution-output','fast-output','llvm-output']) {
        const badge = page.locator('#'+id+' ~ .stdout-removal');
        await expect(badge).toHaveCount(1);
        await expect(badge).toContainText(JSON.stringify(preview));
        await expect(badge).toHaveAttribute('title',`Previous stdout bytes [${start}, ${end})`);
      }
    }
    if (previous?.stdin === stdin) {
      expect(reply.stream.newSteps).toBe(0);
      expect(reply.trace.rows).toEqual([]);
      expect(reply.stream.stdoutRemovals).toEqual([]);
      await expect(page.locator('#execution-output ~ .stdout-removal')).toHaveCount(0);
    }
    if (name === 'parity' && stdin === '5') {
      await occurrences(page,info,reply);
      const called = reply.trace.rows.map(row => reply.trace.calls[row.invocation-1].name);
      expect(called).toContain('parity');
      expect(called).not.toContain('format_parity');
      expect(reply.stream.outputChanges).toEqual([]);
    }
    if (name === 'write extents') {
      const n = stdin.length;
      for (const selector of ['#execution-output','#fast-output','#llvm-output']) {
        const stream = JSON.parse(await page.locator(selector).getAttribute('data-stream'));
        expect(stream.stdoutEdges,selector).toEqual(edges);
        expect(stream.writes,selector).toBe(3);
        expect(stream.effects.map(w => [w.stream,w.offset,w.length]),selector)
          .toEqual([[1,0,n],[1,n,1],[2,n+1,1],[1,n+2,n]]);
      }
    }
    if (name === 'write extents' && stdin === 'a') {
      const removed = reply.stream.stdoutRemovals;
      expect(removed.map(r => [r.start,r.end,r.displayStart,r.displayEnd,r.preview]))
        .toEqual([[1,3,1,3,'bc'],[5,7,6,8,'BC']]);
      for (const r of removed) expect(r.effects[0]).toMatchObject({stream:1,occurrence:expect.any(Number)});
      await expect(page.locator('#execution-output ~ .stdout-removal')).toHaveCount(2);
    }
    previous = reply;
  }
  if (name === 'ROT13' || name === 'write extents') {
    // The first and last byte of 一 change, as do two separated bytes of
    // the four-byte character. ROT13 writes each byte in its own call.
    const separate = name === 'ROT13';
    const suffix = separate ? '' : '|!ABCDEFG';
    await edit(page,info,'一𠀀','一𠀀'+suffix);
    const changed = await edit(page,info,'游🀄','游🀄'+suffix);
    for (const selector of ['#execution-output','#fast-output','#llvm-output']) {
      const pane = page.locator(selector);
      const {revision,outputChanges} = JSON.parse(await pane.getAttribute('data-stream'));
      expect(revision).toBe(changed.id);
      expect(outputChanges.map(c => [c.outputStart,c.outputEnd])).toEqual([[0,1],[2,3],[4,5],[6,7]]);
      const marks = pane.locator('mark');
      await expect(marks).toHaveText(['游','🀄']);
      for (let i = 0; i < 2; i++) {
        const pair = outputChanges.slice(2*i,2*i+2);
        const owners = [...new Set(pair.map(c => c.occurrence))];
        expect(owners).toHaveLength(separate ? 2 : 1);
        const mark = marks.nth(i);
        await expect(mark).toHaveAttribute(separate ? 'data-occurrences' : 'data-occurrence',owners.join(' '));
        expect((await mark.getAttribute('title')).split('\n')).toHaveLength(owners.length);
        if (!separate && selector === '#execution-output')
          await expect(mark).toHaveAttribute('data-invocation',String(pair[0].id));
      }
    }
  }
  if (name === 'write extents') {
    const editor = page.getByRole('textbox',{name:'Tower source'});
    await editor.click();
    await editor.press('ControlOrMeta+a');
    await page.keyboard.insertText(truncated);
    await page.locator('#program-input').fill('𐀀');
    const firstCount = await page.evaluate(() => window.graphEdits.length);
    await page.locator('#execute').click();
    await page.waitForFunction(count => window.graphEdits.length > count,firstCount);
    const first = await page.evaluate(() => window.graphEdits.at(-1));
    await checked(page,first,{displayedMarks:['�','|','�']});
    await checkTruncatedMarks(page,first);
    expect(first.stream.stdoutEdges).toEqual([0,3]);
    const malformed = [['񐁀','�|�',[0,1,2,3]],
      ['񐁀','�|�',[]],['񐁁','�|�',[]],['𐀁','�|�',[0,1,2,3]],['𐀀','�|�',[]]];
    for (const [stdin,output,edges] of malformed) {
      const reply = await edit(page,info,stdin,output);
      await checked(page,reply,{displayedMarks:reply.stream.outputChanges.length === 3
        ? ['�','|','�'] : reply.stream.outputChanges.length === 4 ? ['�','�'] : []});
      expect(reply.stream.stdoutEdges).toEqual(edges);
      await checkTruncatedMarks(page,reply);
    }
  }
  if (name === 'parity') {
    // This program reads one digit. The ordinary backends can run the larger input.
    const overGraphInputLimit = '5'.repeat(65537);
    await edit(page,info,overGraphInputLimit,'1',{error:'input limit'});
    const retry = await edit(page,info,previous.stdin,previous.result.output);
    expect(retry.stream.newSteps).toBe(0);
    expect(retry.opcodeReceipt.writes).toEqual(previous.opcodeReceipt.writes);
    await checked(page,retry);
    await test.step('retyping the displayed byte sends a zero-dispatch worker request', async () => {
      await page.locator('#auto-execute').check();
      await page.waitForFunction(id => window.graphEdits.at(-1)?.id > id,retry.id);
      await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','false');
      const displayed = JSON.parse(await page.locator('#execution-output').getAttribute('data-stream'));
      const input = page.locator('#program-input');
      await input.focus();
      await input.evaluate(el => el.setSelectionRange(0,1));
      await input.press('4');
      await page.waitForFunction(id => window.graphEdits.at(-1)?.id > id,displayed.revision);
      await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','false');
      const same = await page.evaluate(() => window.graphEdits.at(-1));
      expect(same.stdin).toBe('4');
      expect(same.displayedStreamId).toBe(displayed.revision);
      expect(same.stream.previousRevision).toBe(displayed.revision);
      await checked(page,same);
      expect(same.stream).toMatchObject({executionMode:'noop',newSteps:0,changedInputBytes:0});
      expect(same.trace.rows).toEqual([]);
      await info.attach('same-key receipt',{body:JSON.stringify(same),contentType:'application/json'});
    });
  }
}

test('project ZIP reopens with its own checked Graph entry and stdin history', {tag:'@mobile-only'}, async ({page},info) => {
  const program = await source('./zip_expression.tower');
  const base = '(2+3)*(7-4)', changed = '(2+8)*(7-4)';
  const picker = page.locator('#project-kind');
  const toggle = page.locator('#whole-program-temporal');
  const editor = page.getByRole('textbox',{name:'Tower source'});
  const pane = page.locator('#execution-output');
  const documentText = () => editor.evaluate(el => el.cmView.rootView.view.state.doc.toString());
  const selected = () => picker.inputValue();

  async function display(label, temporal) {
    const frame = await page.evaluate(temporal => {
      const pane = document.querySelector('#execution-output');
      const reply = temporal && window.graphEdits.at(-1);
      return {file:document.querySelector('#filename').textContent, stdin:document.querySelector('#program-input').value,
        prior:reply?.displayedStreamId, candidate:reply?.id, displayed:JSON.parse(pane.getAttribute('data-stream')),
        outputs:['execution-output','fast-output','llvm-output'].map(id => [id,document.getElementById(id).textContent]),
        marks:Array.from(pane.querySelectorAll('mark'),mark => mark.textContent),
        sourceMarks:Array.from(document.querySelectorAll('.tw-executed'),mark => [mark.dataset.traceStart,mark.dataset.traceEnd])};
    },temporal);
    await info.attach(label,{body:JSON.stringify(frame),contentType:'application/json'});
  }

  async function run(stdin, stdout, mode, entry = 'main.tower') {
    const reply = await edit(page,info,stdin,stdout,{entry}).finally(() => display(mode+' '+entry,true));
    expect(reply.source).toBe(program);
    expect(reply).toMatchObject({pointerBytes:4,optimize:false,comments:true});
    expectGraphWork(reply.stream,mode);
    await checked(page,reply);
    await expectBackendReceipts(page);
    const print = program.indexOf('print(evaluate_product');
    expect(reply.opcodeReceipt.writes).toMatchObject([{stream:1,offset:0,length:Buffer.byteLength(stdout),
      span:{file:entry,start:print,end:program.indexOf(';',print)}}]);
    if (mode === 'fresh') {
      expect(reply.opcodeReceipt.revision).toBe(reply.id);
      expect(reply.stream.previousRevision).toBeUndefined();
    }
    return reply;
  }

  async function checkRepair(previous, stdin, stdout, entry) {
    const reply = await run(stdin,stdout,'repair',entry);
    expect(reply.streamKey).toBe(previous.streamKey);
    expect(reply.opcodeReceipt.revision).toBe(previous.opcodeReceipt.revision);
    expect(reply.stream).toMatchObject({previousRevision:previous.id,changedInputBytes:1,stdoutEdges:[0,2]});
    const work = await occurrences(page,info,reply);
    const names = reply.trace.rows.map(row => reply.trace.calls[row.invocation-1].name);
    expect(names).toContain('zip_left_operand');
    expect(names).toContain('evaluate_product');
    expect(names).not.toContain('evaluate_right');
    const write = reply.opcodeReceipt.writes[0];
    expect(write).toEqual(previous.opcodeReceipt.writes[0]);
    expect(work.map(({row}) => row)).toContainEqual(expect.objectContaining({id:write.occurrence,source:write.span}));
    return reply;
  }

  async function plain(stdout) {
    await page.locator('#execute').click();
    await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
    for (const id of ['execution-output','fast-output','llvm-output'])
      await expect(page.locator('#'+id)).toHaveJSProperty('textContent',stdout);
    expect(await pane.getAttribute('data-stream')).toBeNull();
    await display('Ordinary execution '+stdout.trim(),false);
  }

  async function target(id, enabled) {
    await page.locator('#build-targets summary').click();
    await page.locator('#'+id).setChecked(enabled);
    await page.locator('#build-targets summary').click();
  }

  await blank(page,program);
  await target('optimize',false);
  const original = await selected();
  const first = await run(base,'15\n','fresh');
  const download = page.waitForEvent('download');
  await page.locator('#save').click();
  const archive = await download;
  const path = info.outputPath(archive.suggestedFilename());
  await archive.saveAs(path);
  await info.attach('saved project',{path,contentType:'application/zip'});
  const saved = await downloadedProject(archive);
  expect(saved).toMatchObject({name:'Checked stdin',active:'main.tower',stdin:base,temporalInput:true,
    files:[{path:'main.tower',text:program}]});

  // Leave a different project displayed and reload, so the exporting editor
  // and its worker cannot supply the imported project's first result.
  page.once('dialog', dialog => dialog.accept('Separate project'));
  await page.locator('#new-project').click();
  await expect(picker.locator('option:checked')).toHaveText('Separate project');
  await expect.poll(documentText).toContain('print(42)');
  await plain('42\n');
  await page.reload();
  await expect(picker.locator('option:checked')).toHaveText('Separate project');
  await expect(toggle).not.toBeChecked();
  const chooser = page.waitForEvent('filechooser');
  await page.locator('#open').click();
  await (await chooser).setFiles(path);
  await expect(picker.locator('option:checked')).toHaveText('Checked stdin');
  expect(await selected()).not.toBe(original);
  await expect(page.locator('#filename')).toHaveText(saved.active);
  await expect.poll(documentText).toBe(program);
  await expect(page.locator('#program-input')).toHaveValue(base);
  await expect(toggle).toBeChecked();
  await expect(page.locator('#optimize')).not.toBeChecked();
  const reopened = await run(base,'15\n','fresh');
  expect(reopened.streamKey).not.toBe(first.streamKey);

  const workers = page.workers().filter(worker => worker.url().endsWith('/execution-worker.js'));
  const resources = await Promise.all(workers.map(worker => worker.evaluate(() =>
    performance.getEntriesByType('resource').map(resource => resource.name)
      .filter(url => /\/tower(?:-threads)?\.wasm$/.test(url)))));
  const reactors = [...new Set(resources.flat())];
  expect(reactors).toHaveLength(1);
  const reactor = await page.request.get(reactors[0]);
  expect(reactor.ok()).toBe(true);
  await info.attach('Graph reactor',{body:JSON.stringify({resources,sha256:
    createHash('sha256').update(await reactor.body()).digest('hex')}),contentType:'application/json'});

  const left = await checkRepair(reopened,changed,'30\n','main.tower');
  const same = await run(changed,'30\n','noop');
  expect(same.stream).toMatchObject({sourceRevision:reopened.id,previousRevision:left.id,changedInputBytes:0});
  expect(same.trace.rows).toEqual([]);
  await expect(page.locator('.tw-executed,#execution-output mark')).toHaveCount(0);
  const undo = await checkRepair(same,base,'15\n','main.tower');
  await target('whole-program-temporal',false);
  await plain('15\n');
  await target('whole-program-temporal',true);
  const restart = await run(base,'15\n','fresh');
  expect(restart.streamKey).not.toBe(undo.streamKey);

  const entry = 'zip_expression.tower';
  page.once('dialog',dialog => dialog.accept(entry));
  await page.locator('#rename-file').click();
  await expect(page.locator('#filename')).toHaveText(entry);
  const renamed = await run(base,'15\n','fresh',entry);
  expect(renamed.streamKey).not.toBe(restart.streamKey);
  await checkRepair(renamed,changed,'30\n',entry);
});

test('blank editor checked Base64',{tag:'@desktop-only'},async ({page},info) => {
  await blank(page,base64);
  const badge = page.locator('#execution-output ~ .stdout-removal');
  async function run(stdin,mode,edges) {
    const reply = await edit(page,info,stdin,Buffer.from(stdin).toString('base64'));
    expect(reply.source).toBe(base64);
    expect(reply.opcodeReceipt.truncated).toBe(false);
    expectGraphWork(reply.stream,mode);
    await checked(page,reply);
    await expectBackendReceipts(page);
    expect(reply.stream.stdoutEdges).toEqual(edges);
    return reply;
  }
  const cold = await run('catdogx','fresh',[0,4,4,8,8,12]);
  await run('batdogx','repair',[1,2]);
  await run('batdigx','repair',[6,7]);
  const full = await run('batdige','repair',[8,10]);
  const writes = full.opcodeReceipt.writes;
  expect(writes).toEqual(cold.opcodeReceipt.writes);
  expect(writes.map(w => [w.stream,w.offset,w.length])).toEqual([[1,0,4],[1,4,4],[1,8,4]]);

  async function checkGroupReuse(reply) {
    const {rows,dispatches:ids} = await opcodeTables(page,reply.opcodeReceipt,reply.opcodeReceipt.idRange);
    expect(rows).toHaveLength(reply.opcodeReceipt.idRange);
    expect(ids).toHaveLength(reply.stream.newSteps);
    // The second visit to the top-level loop begins after write_group returns.
    const headers = rows.filter(row => row.active && row.invocation === 0 &&
      row.source?.file === reply.entry && row.source.start === base64.indexOf('loop {'));
    const firstWrite = rows[writes[0].occurrence-1];
    const [first,second] = headers.sort((a,b) => a.order-b.order);
    expect(first.order).toBeLessThan(firstWrite.order);
    expect(second.order).toBeGreaterThan(firstWrite.order);
    const dispatched = ids.map(id => rows[id-1]);
    expect(dispatched.filter(row => row.recorder || row.order < second.order)).toEqual([]);
    const orders = dispatched.map(row => row.order);
    await info.attach('Group reuse '+reply.id,{body:JSON.stringify({first,firstWrite,second,ids,orders}),contentType:'application/json'});
    return {rows,ids};
  }

  const short = await run('bat','repair',[]);
  expect(short.result.output).toBe('YmF0');
  expect(short.opcodeReceipt.writes).toEqual([writes[0]]);
  await checkGroupReuse(short);
  const effects = writes.slice(1).map((write,i) => ({ordinal:i+1,occurrence:write.occurrence,
    start:write.offset,end:write.offset+write.length,site:write.span,stream:write.stream}));
  expect(short.stream.stdoutRemovals).toMatchObject([{start:4,end:12,preview:'ZGlnZQ==',effects}]);
  await expect(badge).toHaveCount(1);
  await expect(badge).toHaveAttribute('title','Previous stdout bytes [4, 12)');
  await expect(badge).toContainText('"ZGlnZQ=="');

  const undo = await run('batdige','repair',[4,8,8,12]);
  const restored = undo.opcodeReceipt.writes;
  expect(restored).toHaveLength(writes.length);
  expect(restored[0]).toEqual(writes[0]);
  const {rows,ids} = await checkGroupReuse(undo);
  for (const i of [1,2]) {
    const {occurrence} = restored[i];
    expect(restored[i]).toEqual({...writes[i],occurrence});
    expect(occurrence).toBeGreaterThan(short.opcodeReceipt.idRange);
    expect(rows[writes[i].occurrence-1]).toMatchObject({free:true,active:false});
    expect(rows[occurrence-1]).toMatchObject({id:occurrence,active:true,source:writes[i].span});
    expect(ids).toContain(occurrence);
  }
  expect(restored[1].occurrence).not.toBe(restored[2].occurrence);
  expect(undo.stream.outputChanges.map(change => change.occurrence)).toEqual(restored.slice(1).map(w => w.occurrence));
  await expect(badge).toHaveCount(0);

  const repeat = await run('batdige','noop',[]);
  expect(repeat.opcodeReceipt.writes).toEqual(restored);
  const {dispatches} = await opcodeTables(page,repeat.opcodeReceipt);
  expect(dispatches).toEqual([]);
  expect(repeat.trace.rows).toEqual([]);
  expect(repeat.stream.stdoutRemovals).toEqual([]);
  await expect(page.locator('.tw-executed,#execution-output mark')).toHaveCount(0);
  await expect(badge).toHaveCount(0);
});
