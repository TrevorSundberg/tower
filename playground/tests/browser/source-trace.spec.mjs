import {test, expect} from './worker-lifecycle.mjs';
import {expectGraphWork, expectBackendReceipts, observeTemporalGraph} from './project-helpers.mjs';
import {outputText} from './output-text.mjs';

async function openBase64Trace(page, profile) {
  await page.addInitScript(observeTemporalGraph);
  if (profile === 'standard') await page.addInitScript(() => sessionStorage.setItem('tower.compiler-isolation-attempt','1'));
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const preference = await page.addInitScript(() => {
    localStorage.setItem('tower-project-selected-v1','example:base64');
    localStorage.setItem('tower-auto-execute-v1','false');
  });
  await page.goto('/playground/');
  await preference.dispose();
  await expect(page.locator('#project-kind')).toHaveValue('example:base64');
  await expect(page.locator('#auto-execute')).not.toBeChecked();
  await expect(page.locator('#status')).toContainText('Complete');
  expect(await page.evaluate(() => crossOriginIsolated)).toBe(profile === 'bundled');
  await page.locator('#build-targets summary').click();
  await page.locator('#trace-source').check();
  await page.locator('#build-targets summary').click();
  return errors;
}

// The picker repaints synchronously. Read the resulting CodeMirror ranges,
// including source outside the viewport, before selecting the next invocation.
function traceDecorations(element) {
  const view = element.cmView.rootView.view, marks = [];
  for (const field of view.state.facet(view.constructor.decorations)) {
    if (typeof field === 'function') continue;
    for (const mark = field.iter(); mark.value; mark.next()) {
      const {class:cls, attributes, widget} = mark.value.spec;
      if (cls === 'tw-executed' || widget?.span) marks.push({
        text:view.state.doc.sliceString(mark.from,mark.to), attributes,
        from:mark.from, to:mark.to, branch:widget?.span,
      });
    }
  }
  return marks;
}

async function executeAfter(page, previousRevision) {
  await page.locator('#execute').click();
  const next = await page.waitForFunction(previous => {
    const label = document.getElementById('trace-status').textContent;
    const revision = Number(label.match(/^Revision (\d+)/)?.[1]);
    return revision > previous && revision;
  }, previousRevision);
  return next.jsonValue();
}

for (const profile of ['bundled', 'standard']) test.describe(() => {
  test.use({ownContext:profile === 'standard'});   // the service worker of a shared one isolates every page
  test(profile + ' Graph highlights reached Base64 arms in the ordinary editor', {tag:profile === 'bundled' ? '@mobile-only' : '@desktop-only'}, async ({page}, info) => {
    const errors = await openBase64Trace(page,profile);
    const input = page.locator('#program-input'), editor = page.getByRole('textbox',{name:'Tower source'});
    const select = page.locator('#trace-call'), status = page.locator('#trace-status');
    let source = await outputText(page,'editor');
    async function expectMarkAt(needle, reached) {
      const position = source.indexOf(needle);
      expect(position).toBeGreaterThanOrEqual(0);
      const byte = Buffer.byteLength(source.slice(0,position));
      await editor.evaluate((element,pos) => {
        const view = element.cmView.rootView.view;
        view.dispatch({effects:view.constructor.scrollIntoView(pos,{y:'center'})});
      },position);
      await expect.poll(() => editor.locator('.tw-executed').evaluateAll((marks,at) =>
        marks.some(mark => Number(mark.dataset.traceStart) <= at && at < Number(mark.dataset.traceEnd)),byte),
        {message:needle}).toBe(reached);
    }
    const currentRevision = async () => Number((await status.textContent()).match(/^Revision (\d+)/)?.[1] ?? 0);
    async function run(text, mode = 'repair', multibyte = false) {
      const previousRevision = await currentRevision();
      if (await input.inputValue() !== text) await input.fill(text);
      await executeAfter(page,previousRevision);
      await expect(page.locator('#execution-output')).toHaveText(Buffer.from(text).toString('base64'));
      await expect(page.locator('#execution-status')).toContainText('Finished');
      await expect(status).toContainText('recorded calls');
      await expect(select).toHaveValue('0');
      const receipt = JSON.parse(await page.locator('#execution-output').getAttribute('data-stream'));
      expectGraphWork(receipt,mode);
      const trace = await page.evaluate(() => window.temporalGraphTrace);
      expect(trace.revision).toBe(receipt.revision);
      expect(await select.locator('option').evaluateAll(options => options.map(o => Number(o.value))))
        .toEqual([0, ...trace.calls.map(call => call.id)]);
      const encoders = trace.calls.filter(call => call.name === 'encode_group');
      if (mode === 'noop') {
        expect(trace.calls).toEqual([]);
        expect(trace.rows).toEqual([]);
        expect(await editor.evaluate(traceDecorations)).toEqual([]);
        return;
      }
      if (mode === 'fresh') expect(encoders).toHaveLength(Math.ceil(Buffer.byteLength(text) / 3));
      const call = encoders.at(-1);
      if (!call) return;
      await select.selectOption(String(call.id));
      const rows = trace.rows.filter(row => row.invocation === call.id);
      const guards = [...source.matchAll(/count > ([12])/g)];
      expect(guards).toHaveLength(4); // Two if conditions and two padding choices.
      const marks = await editor.evaluate(traceDecorations);
      const counts = call.mode === 'full' ? 'full 1 · replay 0' : 'full 0 · replay 1';
      for (const match of guards) {
        const guard = match[0], position = match.index;
        const byte = Buffer.byteLength(source.slice(0,position));
        const end = byte + Buffer.byteLength(guard);
        const edges = rows.filter(row => row.span?.start === byte && row.span.end === end &&
          ['true','false'].includes(row.event));
        if (mode === 'fresh') {
          const count = (Buffer.byteLength(text) - 1) % 3 + 1;
          expect(edges.map(row => row.event)).toEqual([String(count > Number(match[1]))]);
        }
        const painted = marks.filter(mark => mark.attributes?.['data-trace-start'] === String(byte) &&
          mark.attributes['data-trace-end'] === String(end));
        for (const result of ['true','false']) {
          expect(painted.some(mark => mark.text === guard && mark.attributes.title.includes(result+' · '+counts)))
            .toBe(edges.some(row => row.event === result));
        }
        if (!multibyte) continue;
        // Verify the UTF-8 byte range on the rendered, scrolled source too.
        await editor.evaluate((element,pos)=>{
          const view=element.cmView.rootView.view;
          view.dispatch({effects:view.constructor.scrollIntoView(pos,{y:'center'})});
        },position);
        const mark = editor.locator('[data-trace-start="'+byte+'"][data-trace-end="'+end+'"][title*="'+edges[0].event+' · '+counts+'"]');
        await expect(mark.first()).toHaveText(guard);
      }
      if (multibyte) await page.screenshot({path:info.outputPath('source-trace.png')});
    }
    await run('catdogx','fresh');
    await run('catdogxy');
    const writtenOutput = page.locator('#execution-output .stdout-change');
    await expect(writtenOutput).toHaveText(['Hk']);
    await run('catdogxy','noop');
    await expect(writtenOutput).toHaveCount(0);
    for (const text of ['catdogowl','catdigowl','catdogx','catdogxy','catdogxyz']) await run(text);
    await run('catdogxyz','noop');
    await run('catXdogxyz');
    await run('catdoge');
    // Exercise the actual keyboard and the stock auto-run and trace controls.
    const targets = page.locator('#build-targets summary');
    await targets.click();
    await page.locator('#trace-source').uncheck();
    await targets.click();
    await page.locator('#auto-execute').check();
    await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
    await page.evaluate(() => {
      const requests = window.base64StdinRequests = [];
      const post = Worker.prototype.postMessage;
      Worker.prototype.postMessage = function(message, ...rest) {
        if (message.streamKey) requests.push({backend:message.backend, stdin:message.stdin, edit:message.stdinReplacement, id:message.id});
        return post.call(this,message,...rest);
      };
    });
    function expectInputRequests(requests, receipt, previous, current) {
      expect(requests.map(r => r.backend).sort()).toEqual(['fast','interpreter','llvm']);
      for (const request of requests) {
        expect(request.id).toBe(receipt.revision);
        if (request.stdin !== undefined || request.edit === undefined) expect(request.stdin).toBe(current);
        if (request.edit === undefined) continue;
        const {base,offset,removed,text} = request.edit;
        const bytes = Buffer.from(previous);
        expect(base).toBe(receipt.previousRevision);
        expect(offset).toBeGreaterThanOrEqual(0);
        expect(removed).toBeGreaterThanOrEqual(0);
        expect(offset + removed).toBeLessThanOrEqual(bytes.length);
        expect(Buffer.concat([bytes.subarray(0,offset),Buffer.from(text),bytes.subarray(offset+removed)]))
          .toEqual(Buffer.from(current));
      }
    }
    await input.focus();
    let previousStdin = await input.inputValue();
    for (const [key,stdin,mark] of [['w','catdwge','Hd'],['o','catdoge','G9']]) {
      await input.evaluate(el => el.setSelectionRange(4,5));
      await input.press(key);
      await expect(input).toHaveValue(stdin);
      await expect(writtenOutput).toHaveText([mark]);
      await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
      const receipt = JSON.parse(await page.locator('#execution-output').getAttribute('data-stream'));
      expectGraphWork(receipt,'repair');
      expect(receipt).toMatchObject({stdoutEdges:[5,7]});
      const requests = await page.evaluate(id => window.base64StdinRequests.filter(r => r.id === id),receipt.revision);
      expectInputRequests(requests,receipt,previousStdin,stdin);
      previousStdin = stdin;
    }
    expect((await editor.evaluate(traceDecorations)).length).toBeGreaterThan(0);
    const readStream = async () => JSON.parse(await page.locator('#execution-output').getAttribute('data-stream'));
    const prior = await readStream();
    const requestCount = await page.evaluate(() => window.base64StdinRequests.length);
    await input.evaluate(el => el.setSelectionRange(3,4));
    await input.press('d');
    await expect(input).toHaveValue('catdoge');
    await expect.poll(readStream).toMatchObject({previousRevision:prior.revision, executionMode:'noop'});
    const same = await readStream();
    expect(same.revision).toBeGreaterThan(prior.revision);
    expectGraphWork(same,'noop');
    expect(same).toMatchObject({version:2,sourceRevision:prior.sourceRevision,stdoutRemovals:[],effects:prior.effects});
    await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
    await expect(page.locator('#guest-run')).toHaveText('Guest · finished · 0 steps');
    const requests = await page.evaluate(start => window.base64StdinRequests.slice(start),requestCount);
    expectInputRequests(requests,same,previousStdin,'catdoge');
    expect(await editor.evaluate(traceDecorations)).toEqual([]);
    for (const id of ['execution-output','fast-output','llvm-output']) {
      await expect(page.locator('#'+id)).toHaveText('Y2F0ZG9nZQ==');
      await expect(page.locator('#'+id+' mark')).toHaveCount(0);
    }
    await input.evaluate(el => el.setSelectionRange(3,7));
    await input.press('Backspace');
    await expect(input).toHaveValue('cat');
    for (const id of ['execution-output','fast-output','llvm-output']) {
      const pane = page.locator('#'+id);
      await expect(pane).toHaveText('Y2F0');
      await expect(pane.locator('mark')).toHaveCount(0);
    }
    await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
    const stream = JSON.parse(await page.locator('#execution-output').getAttribute('data-stream'));
    expectGraphWork(stream,'repair');
    expect(stream).toMatchObject({stdoutEdges:[],outputChanges:[],outputCalls:[],
      stdoutRemoval:{start:4,end:12,preview:'ZG9nZQ=='}});
    await expectMarkAt('platform_read(0',true);
    // The caller's assignment can dispatch while its read_group call remains reusable.
    const readSite = Buffer.byteLength(source.slice(0,source.indexOf('read_group(&input')));
    const shrinkTrace = await page.evaluate(() => window.temporalGraphTrace);
    expect(shrinkTrace.revision).toBe(stream.revision);
    const atRead = shrinkTrace.rows.filter(row => row.span?.file === 'main.tower' &&
      row.span.start <= readSite && readSite < row.span.end);
    expect(atRead.some(row => row.event === 'call')).toBe(false);
    await expectMarkAt('read_group(&input',atRead.length > 0);
    for (const needle of ['write_group(&output','platform_write(1','convert(u32, input[0])'])
      await expectMarkAt(needle,false);
    await page.locator('#auto-execute').uncheck();
    await targets.click();
    await page.locator('#trace-source').check();
    await targets.click();
    await run('cat','noop');
    await expect(writtenOutput).toHaveCount(0);
    expect(await editor.evaluate(traceDecorations)).toEqual([]);

    source = '// é 🌍\n' + source;
    await editor.click(); await editor.press('ControlOrMeta+a'); await page.keyboard.insertText(source);
    await expect(page.locator('#source-trace')).toBeHidden();
    await run('cat','fresh',true);
    await select.selectOption('0');
    for (const needle of ['read_group(&input','write_group(&output','platform_read(0','platform_write(1','convert(u32, input[0])'])
      await expectMarkAt(needle,true);
    const calls = await select.locator('option').allTextContents();
    const reads = calls.filter(label => label.includes(' read_group '));
    expect(reads).toHaveLength(2);
    expect(calls.filter(label => label.includes('output ['))).toEqual([
      expect.stringMatching(/ platform_write .*output \[0, 4\)/),
    ]);
    const eofByte = Buffer.byteLength(source.slice(0,source.indexOf('n == 0')));
    const converted = 'convert(usize, n)';
    const convertedByte = Buffer.byteLength(source.slice(0,source.indexOf(converted)));
    for (const [i,label] of reads.entries()) {
      await select.selectOption({label});
      await expectMarkAt('platform_read(0',true);
      const marks = await editor.evaluate(traceDecorations);
      expect(marks.some(mark => mark.text === converted &&
        Number(mark.attributes?.['data-trace-start']) === convertedByte)).toBe(i === 0);
      const guard = editor.locator(`[data-trace-start="${eofByte}"][title*="${i === 1} · full 1 · replay 0"]`);
      await expect(guard.first()).toHaveText('n == 0');
    }
    const freshTrace = await page.evaluate(() => window.temporalGraphTrace);
    const leaves = freshTrace.calls.filter(call => ['platform_read','platform_write'].includes(call.name));
    expect(leaves).toHaveLength(3);
    for (const leaf of leaves) {
      await select.selectOption(String(leaf.id));
      const rows = freshTrace.rows.filter(row => row.invocation === leaf.id);
      expect(rows).toHaveLength(1);
      expect(rows[0]).toMatchObject({event:leaf.name === 'platform_read' ? 'value' : 'statement',span:leaf.site});
      const marks = await editor.evaluate(traceDecorations);
      expect(marks).toHaveLength(1);
      expect(marks[0].attributes).toMatchObject({'data-trace-start':String(leaf.site.start),'data-trace-end':String(leaf.site.end)});
      expect(marks[0].text).toBe(Buffer.from(source).subarray(leaf.site.start,leaf.site.end).toString());
    }
    await expect(page.locator('#file-tree [data-path="stdin_groups.tower"]')).toHaveCount(0);
    await select.selectOption({label:(await select.locator('option').allTextContents()).find(call=>call.includes(' write_group '))});
    await expectMarkAt('platform_write(1',true);
    await expectMarkAt('platform_read(0',false);
    expect(errors).toEqual([]);
  });

  test(profile + ' Base64 links separated stdout changes to their executed writes', {tag:profile === 'standard' ? '@mobile-only' : '@desktop-only'}, async ({page}, info) => {
    const errors = await openBase64Trace(page,profile);
    const input = page.locator('#program-input'), select = page.locator('#trace-call');
    const editor = page.locator('#editor .cm-content');
    const source = Buffer.from(await outputText(page,'editor'));
    // Start each profile with the other's edited value for a cold stdout control.
    const pair = ['ABCcatcatdogXYZ','ABDcatcatdogXYW'];
    const stdoutRanges = {
      fresh:[[0,4],[4,8],[8,12],[12,16],[16,20]],
      repair:[[3,4],[19,20]],
      noop:[],
    };
    const [initial,edited] = profile === 'bundled' ? pair : pair.reverse();
    const observations = [];
    let previous, revision = 0;
    for (const [text,mode] of [[initial,'fresh'],[edited,'repair'],[edited,'noop'],[initial,'repair']]) {
      if (text !== previous) await input.fill(text);
      revision = await executeAfter(page,revision);
      await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
      const encoded = Buffer.from(text).toString('base64');
      const trace = await page.evaluate(() => window.temporalGraphTrace);
      expect(trace.revision).toBe(revision);
      const encoders = trace.calls.filter(call => call.name === 'encode_group');
      const writes = trace.calls.filter(call => call.name === 'platform_write');
      const options = await select.locator('option').evaluateAll(elements => elements.map(option =>
        ({id:Number(option.value), label:option.textContent})));
      expect(options).toEqual([{id:0,label:'All invocations'}, ...trace.calls.map(call => ({
        id:call.id, label:expect.stringContaining('#'+call.id+' '+(call.name || 'entry')+' ·'),
      }))]);
      if (mode === 'noop') {
        expect(trace.calls).toEqual([]);
        expect(trace.rows).toEqual([]);
      } else {
        expect(trace.rows.length, 'changed input must trace source operations').toBeGreaterThan(0);
      }

      const sourceSelections = [];
      for (const id of [0, ...encoders.map(call => call.id)]) {
        await select.selectOption(String(id));
        const marks = await editor.evaluate(traceDecorations);
        expect(trace.opcodeVersion).toBe(2);
        const ranges = new Set();
        for (const row of trace.rows) {
          if (id && row.invocation !== id) continue;
          const span = row.span;
          if (span?.file === 'main.tower' && span.start < span.end) ranges.add(['source',span.start,span.end].join('/'));
        }
        if (id === 0 && mode !== 'noop') {
          expect(ranges.size, 'changed input must have a displayable source span').toBeGreaterThan(0);
        }
        const painted = new Set();
        const column = byte => source.subarray(0,byte).toString().length;
        const columns = marks.map(({attributes,branch}) => {
          const start = branch?.start ?? Number(attributes['data-trace-start']);
          const end = branch?.end ?? Number(attributes['data-trace-end']);
          painted.add([branch ? 'branch' : 'source',start,end].join('/'));
          return [column(start), column(branch ? start : end)];
        });
        // One comparison for all. There are hundreds, and Playwright records each as a step.
        expect(marks.map(({from,to}) => [from,to])).toEqual(columns);
        expect(painted, 'source decorations for invocation '+id).toEqual(ranges);
        if (id && mode === 'fresh') expect(marks.map(mark => mark.text)).toContain('convert(u32, input[0])');
        sourceSelections.push({id,ranges:[...painted]});
      }
      const panes = {};
      await expectBackendReceipts(page);
      for (const id of ['execution-output','fast-output','llvm-output']) {
        const pane = page.locator('#'+id);
        await expect(pane).toHaveText(encoded);
        const stream = JSON.parse(await pane.getAttribute('data-stream'));
        const marks = await pane.evaluate(element => {
          let start = 0;
          const result = [];
          for (const node of element.childNodes) {
            // The fixture's stdout is Base64, so each displayed character is one byte.
            const end = start + node.textContent.length;
            if (node.nodeName === 'MARK') result.push({start,end,text:node.textContent,id:Number(node.dataset.invocation)});
            start = end;
          }
          return result;
        });
        if (id === 'execution-output') {
          expect(stream.revision).toBe(revision);
          expectGraphWork(stream,mode);
          const expectedRanges = stdoutRanges[mode];
          const attributed = expectedRanges.map(([start,end]) => {
            const call = writes.find(write => write.outputStart <= start && end <= write.outputEnd);
            expect(call, 'executed write covering stdout ['+start+','+end+')').toBeDefined();
            return {start,end,id:call.id};
          });
          expect(stream.stdoutEdges).toEqual(expectedRanges.flat());
          expect(stream.outputChanges.map(c => ({start:c.outputStart,end:c.outputEnd,id:c.id}))).toEqual(attributed);
          expect(marks).toEqual(attributed.map(mark => ({...mark,text:encoded.slice(mark.start,mark.end)})));
        } else {
          const backend = id === 'fast-output' ? 'fast' : 'llvm';
          expect(stream).toMatchObject({revision,backend,executionMode:mode});
          expect(marks.map(({start,end}) => [start,end])).toEqual(stdoutRanges[mode]);
        }
        panes[id] = {encoded,stream,marks};
      }
      observations.push({revision,text,trace,options,sourceSelections,panes});
      previous = text;
    }
    await info.attach('bracketed-stdin.json',{body:JSON.stringify(observations),contentType:'application/json'});
    expect(errors).toEqual([]);
  });
});
