import {test, expect} from './worker-lifecycle.mjs';
import {expectGraphWork, expectPlainBackends, observeTemporalGraph} from './project-helpers.mjs';
import {outputText} from './output-text.mjs';

async function openBase64Trace(page, profile) {
  await page.addInitScript(observeTemporalGraph);
  if (profile === 'standard') await page.addInitScript(() => sessionStorage.setItem('tower.compiler-isolation-attempt','1'));
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  expect(await page.evaluate(() => crossOriginIsolated)).toBe(profile === 'bundled');
  await page.locator('#auto-execute').uncheck();
  await page.selectOption('#project-kind','example:base64');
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
  }, previousRevision, {timeout:10000});
  return next.jsonValue();
}

for (const profile of ['bundled', 'standard']) {
  test(profile + ' Graph highlights reached Base64 arms in the ordinary editor', {tag:profile === 'bundled' ? '@mobile-only' : '@desktop-only'}, async ({page}, info) => {
    test.setTimeout(150000);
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
        if (message.streamKey) requests.push({backend:message.backend, stdin:message.stdin});
        return post.call(this,message,...rest);
      };
    });
    await input.focus();
    for (const [key,stdin,mark] of [['w','catdwge','Hd'],['o','catdoge','G9']]) {
      await input.evaluate(el => el.setSelectionRange(4,5));
      await input.press(key);
      await expect(input).toHaveValue(stdin);
      await expect(writtenOutput).toHaveText([mark]);
      await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
      const receipt = JSON.parse(await page.locator('#execution-output').getAttribute('data-stream'));
      expectGraphWork(receipt,'repair');
      expect(receipt).toMatchObject({stdoutEdges:[5,7]});
      expect(await page.evaluate(text => window.base64StdinRequests.filter(r => r.stdin === text)
        .map(r => r.backend).sort(),stdin)).toEqual(['fast','interpreter','llvm']);
    }
    expect((await editor.evaluate(traceDecorations)).length).toBeGreaterThan(0);
    await input.evaluate(el => el.setSelectionRange(3,4));
    await input.press('d');
    await expect(input).toHaveValue('catdoge');
    await expect(page.locator('#guest-run')).toHaveText('Stdin unchanged · no guest execution');
    expect(await editor.evaluate(traceDecorations)).toEqual([]);
    for (const id of ['execution-output','fast-output','llvm-output']) {
      await expect(page.locator('#'+id)).toHaveText('Y2F0ZG9nZQ==');
      await expect(page.locator('#'+id+' mark')).toHaveCount(0);
    }
    // Let the normal zero-delay auto-run dispatch reach the worker boundary.
    expect(await page.evaluate(() => new Promise(resolve => setTimeout(() =>
      resolve(window.base64StdinRequests.length),0)))).toBe(6);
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
    for (const needle of ['read_group(&input','write_group(&output','platform_write(1','convert(u32, input[0])'])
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
    expect(calls.filter(label => label.includes(' write_group '))).toEqual([
      expect.stringContaining('output [0, 4)'),
    ]);
    const eofByte = Buffer.byteLength(source.slice(0,source.indexOf('n == 0')));
    for (const [i,label] of reads.entries()) {
      await select.selectOption({label});
      await expectMarkAt('platform_read(0',true);
      await expectMarkAt('convert(usize, n)',i === 0);
      const guard = editor.locator(`[data-trace-start="${eofByte}"][title*="${i === 1} · full 1 · replay 0"]`);
      await expect(guard.first()).toHaveText('n == 0');
    }
    const leaves = calls.filter(label => / platform_(read|write) /.test(label));
    expect(leaves).toHaveLength(3);
    for (const label of leaves) {
      await select.selectOption({label});
      // A host call has a recorded site in its caller and no guest body.
      expect(await editor.evaluate(traceDecorations)).toEqual([]);
    }
    await expect(page.locator('#file-tree [data-path="stdin_groups.tower"]')).toHaveCount(0);
    await select.selectOption({label:(await select.locator('option').allTextContents()).find(call=>call.includes(' write_group '))});
    await expectMarkAt('platform_write(1',true);
    await expectMarkAt('platform_read(0',false);
    expect(errors).toEqual([]);
  });

  test(profile + ' Base64 links separated stdout changes to their executed writes', {tag:profile === 'standard' ? '@mobile-only' : '@desktop-only'}, async ({page}, info) => {
    test.setTimeout(90000);
    const errors = await openBase64Trace(page,profile);
    const input = page.locator('#program-input'), select = page.locator('#trace-call');
    const editor = page.locator('#editor .cm-content');
    // Start each profile with the other's edited value for a cold stdout control.
    const pair = ['ABCcatcatdogXYZ','ABDcatcatdogXYW'];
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
      for (const [name, calls] of [['encode_group',encoders],['platform_write',writes]]) {
        const options = select.locator('option').filter({hasText:' '+name+' '});
        expect(await options.evaluateAll(elements => elements.map(option => Number(option.value))))
          .toEqual(calls.map(call => call.id));
        if (mode === 'fresh') expect(calls).toHaveLength(encoded.length / 4);
        if (mode === 'noop') expect(calls).toEqual([]);
      }
      const markCounts = [];
      for (const call of encoders) {
        await select.selectOption(String(call.id));
        const marks = await editor.evaluate(traceDecorations);
        const rows = trace.rows.filter(row => row.invocation === call.id && row.span?.file === 'main.tower' &&
          row.event !== 'address' && (trace.mapped || row.event !== 'statement'));
        const ranges = new Set(rows.map(row => row.span.start + '/' + row.span.end));
        for (const {attributes} of marks.filter(mark => mark.attributes)) {
          expect(ranges.has(attributes['data-trace-start'] + '/' + attributes['data-trace-end'])).toBe(true);
        }
        if (mode === 'fresh') expect(marks.map(mark => mark.text)).toContain('convert(u32, input[0])');
        markCounts.push(marks.length);
      }
      const panes = {};
      await expectPlainBackends(page);
      for (const id of ['execution-output','fast-output','llvm-output']) {
        const pane = page.locator('#'+id);
        await expect(pane).toHaveText(encoded);
        const stream = JSON.parse(await pane.getAttribute('data-stream'));
        if (id === 'execution-output') expectGraphWork(stream,mode);
        else expect(stream).toBeNull();
        const marks = await pane.locator('mark').evaluateAll(elements => elements.map(mark =>
          ({text:mark.textContent,invocation:mark.dataset.invocation})));
        if (previous !== undefined) {
          const changed = id === 'execution-output' && mode === 'repair' ? [3,19] : [];
          expect(marks).toEqual(changed.map(offset => {
            const write = writes.find(call => call.outputStart <= offset && offset < call.outputEnd);
            expect(write, 'write covering stdout byte '+offset).toBeDefined();
            return {text:encoded[offset],invocation:String(write.id)};
          }));
        }
        panes[id] = {encoded,stream,marks};
      }
      observations.push({revision,text,markCounts,panes});
      previous = text;
    }
    await info.attach('bracketed-stdin.json',{body:JSON.stringify(observations),contentType:'application/json'});
    expect(errors).toEqual([]);
  });
}
