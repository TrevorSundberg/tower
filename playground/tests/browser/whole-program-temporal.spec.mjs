import {readFile} from 'node:fs/promises';
import {expect, test} from './failure-diagnostics.mjs';
import {downloadedProject, openManualEditor} from './project-helpers.mjs';

const rot13 = (await readFile(new URL('./whole-program-rot13.tower', import.meta.url), 'utf8')).replaceAll('\r\n', '\n');
const numeric = (await readFile(new URL('../../../scaffolding/tests/whole_program_numeric_fixture.tower', import.meta.url), 'utf8')).replaceAll('\r\n', '\n');
const cumulative = `import tower;
import library.platform;

var byte: u8 = 0;
var total: u8 = 0;
loop {
    var n = platform_read(0, &byte, 1);
    if n < 0 { trap("Could not read stdin", 0); }
    if n == 0 { break; }
    total = (total + byte - 48) % 10;
    var digit: u8 = total + 48;
    if platform_write(1, &digit, 1) != 1 {
        trap("Could not write stdout", 0);
    }
}
`;

const panes = {interpreter:'execution-output', fast:'fast-output', llvm:'llvm-output'};
const mode = 'wholeProgramTemporal';
const changes = stream => (stream.outputChanges ?? []).map(({outputStart, outputEnd}) => [outputStart, outputEnd]);

test('regular Graph execution repairs stdin and preserves guest state', {tag:'@desktop-only'}, async ({page}, info) => {
  test.setTimeout(240000);
  page.setDefaultTimeout(10000);
  await page.addInitScript(() => {
    window.executionReplies = [];
    window.Worker = class extends Worker {
      constructor(...args) {
        super(...args);
        const requests = new Map();
        const post = this.postMessage;
        this.postMessage = function (message, ...transfer) {
          const {backend, id, wholeProgramTemporal, streamKey, displayedStreamId, entry, files} = message;
          if (backend) requests.set(id, {backend, command:message.command, sourceRevision:message.sourceRevision, wholeProgramTemporal, streamKey, displayedStreamId,
            entry, source:files?.find(file => file.path === entry)?.text});
          return post.call(this, message, ...transfer);
        };
        this.addEventListener('message', ({data}) => {
          const request = requests.get(data.id);
          const result = data.result ?? (data.error ? {status:'error', error:data.error} : undefined);
          if (!request || !['done','error'].includes(result?.status)) return;
          requests.delete(data.id);
          window.executionReplies.push({...request, id:data.id, result,
            stream:data.stream, streamStatus:data.streamStatus, trace:data.trace});
        });
      }
    };
  });

  const evidence = [];
  const editor = page.getByRole('textbox', {name:'Tower source'});
  const output = page.locator('#execution-output');
  const toggle = page.locator('#whole-program-temporal');
  const targets = page.locator('#build-targets summary');
  const input = page.locator('#program-input');
  const project = page.locator('#project-kind');
  const sourceText = () => editor.evaluate(el => el.cmView.rootView.view.state.doc.toString());
  async function setTemporal(enabled) {
    await targets.click();
    await toggle.setChecked(enabled);
    await targets.click();
  }
  async function paste(source) {
    await expect(page.locator('#filename')).toHaveText('main.tower');
    await editor.click();
    await editor.press('ControlOrMeta+a');
    await page.keyboard.insertText(source);
    expect(await sourceText()).toBe(source);
  }
  async function run(stdin, stdout, temporal = true, reads = Buffer.byteLength(stdin) + 1) {
    const source = await sourceText();
    await input.fill(stdin);
    const start = await page.evaluate(() => window.executionReplies.length);
    await page.locator('#execute').click();
    await page.waitForFunction(start => window.executionReplies.length >= start + 3, start, {timeout:30000});
    const replies = await page.evaluate(start => window.executionReplies.slice(start), start);
    expect(replies).toHaveLength(3);
    evidence.push({stdin, stdout, replies});
    expect(new Set(replies.map(reply => reply.backend))).toEqual(new Set(Object.keys(panes)));
    expect(new Set(replies.map(reply => reply.id)).size).toBe(1);
    for (const reply of replies) {
      expect(reply.result.status, JSON.stringify(reply.result)).toBe('done');
      if (reply.command === 'repairInput') {
        const previous = evidence.at(-2).replies.find(item => item.backend === reply.backend);
        expect(reply.sourceRevision).toBe(previous.stream.sourceRevision);
        expect(reply.stream.previousRevision).toBe(previous.id);
      } else {
        expect(reply.entry).toBe('main.tower');
        expect(reply.source).toBe(source);
      }
      const pane = page.locator('#' + panes[reply.backend]);
      await expect(pane).toHaveJSProperty('textContent', stdout);
      if (!temporal) {
        expect(reply.stream).toBeUndefined();
        await expect(pane.locator('mark.stdout-change')).toHaveCount(0);
      } else if (reply.backend !== 'interpreter') {
        expect(reply.stream).toMatchObject({mode,backend:reply.backend,revision:reply.id,bytes:Buffer.byteLength(stdout)});
        expect(JSON.parse(await pane.getAttribute('data-stream'))).toEqual(reply.stream);
        const marks = await pane.locator('mark.stdout-change').evaluateAll(nodes =>
          nodes.map(mark => ({text:mark.textContent,occurrence:Number(mark.dataset.occurrence)})));
        expect(marks).toEqual(reply.stream.outputChanges.map(({outputStart,outputEnd,occurrence}) =>
          ({text:stdout.slice(outputStart,outputEnd),occurrence})));
        const sourceBytes = Buffer.from(source);
        for (const {site} of [...reply.stream.outputChanges,...reply.stream.stdoutRemovals.flatMap(group => group.effects ?? [group])]) {
          expect(site?.file).toBe('main.tower');
          expect(sourceBytes.subarray(site.start,site.end).toString()).toMatch(/^platform_write\(1, &(byte|digit), 1\)$/);
        }
      }
    }
    await expect(page.locator('#execution-status')).toHaveText(/Finished.*backends match/);
    const graph = replies.find(reply => reply.backend === 'interpreter');
    if (!temporal) {
      expect(graph.wholeProgramTemporal).not.toBe(true);
      return graph;
    }
    expect(graph.wholeProgramTemporal).toBe(true);
    expect(graph.streamKey).toEqual(expect.any(String));
    expect(graph.stream).toMatchObject({mode, revision:graph.id, bytes:Buffer.byteLength(stdout),
      displayBytes:Buffer.byteLength(stdout), reads, writes:stdout.length});
    const displayed = await output.getAttribute('data-stream');
    expect(JSON.parse(displayed)).toEqual(graph.stream);
    return graph;
  }
  function fresh(graph) {
    expect(graph.stream).toMatchObject({executionMode:'fresh', retained:false, reusedSteps:0, previousBytes:0});
    expect(graph.stream.newSteps).toBeGreaterThan(0);
  }
  async function repair(previous, graph, source, stdout, ranges, removal) {
    expect(graph.streamKey).toBe(previous.streamKey);
    expect(graph.displayedStreamId).toBe(previous.id);
    const {stream, trace} = graph;
    const selector = page.getByLabel('Trace backend');
    const fastTrace = evidence.at(-1).replies.find(reply => reply.backend === 'fast').trace;
    await selector.selectOption('fast');
    const fastSites = fastTrace.rows.filter(row => row.span?.file === 'main.tower').map(row => row.span.start+'-'+row.span.end);
    const painted = await editor.evaluate(el => {
      const view = el.cmView.rootView.view;
      const spans = [];
      for (const decorations of view.state.facet(view.constructor.decorations)) {
        if (typeof decorations === 'function') continue;
        for (let mark = decorations.iter(); mark.value; mark.next()) {
          if (mark.value.spec.class !== 'tw-executed') continue;
          const attrs = mark.value.spec.attributes;
          spans.push(attrs['data-trace-start']+'-'+attrs['data-trace-end']);
        }
      }
      return spans;
    });
    expect(new Set(painted)).toEqual(new Set(fastSites));
    await selector.selectOption('interpreter');
    expect(stream).toMatchObject({retained:true, previousRevision:previous.id,
      executionMode:stream.newSteps ? 'repair' : 'noop', previousBytes:previous.stream.bytes});
    expect(stream.reusedSteps).toBeGreaterThan(0);
    expect(changes(stream)).toEqual(ranges);
    const fast = evidence.at(-1).replies.find(reply => reply.backend === 'fast').stream;
    expect(changes(fast)).toEqual(ranges);
    expect(fast.executionMode).toBe(stream.executionMode);
    expect(fast.stdoutRemovals.map(({start,end}) => ({start,end}))).toEqual(removal ? [removal] : []);
    const llvm = evidence.at(-1).replies.find(reply => reply.backend === 'llvm').stream;
    expect(llvm).toMatchObject({retained:true,previousRevision:previous.id,executionMode:stream.executionMode});
    expect(changes(llvm)).toEqual(ranges);
    const lost = removal ? Array.from({length:removal.end-removal.start}, (_,i) => removal.start+i) : [];
    expect(llvm.stdoutRemovals.map(({start,end}) => [start,end])).toEqual(removal ? [[removal.start,removal.end]] : []);
    const llvmEffects = llvm.stdoutRemovals.flatMap(group => group.effects ?? [group]);
    expect(llvmEffects.map(({start,end}) => [start,end])).toEqual(lost.map(i => [i,i+1]));
    const badges = page.locator('#llvm-output ~ .stdout-removal');
    expect(await badges.evaluateAll(nodes => nodes.map(n => [n.title, n.dataset.occurrences])))
      .toEqual(llvm.stdoutRemovals.map(r => [
        `Previous stdout bytes [${r.start}, ${r.end})`,
        (r.effects ?? [r]).map(effect => effect.occurrence).filter(id => id !== undefined).join(' ')]));
    const write = Buffer.byteLength(source.slice(0, source.indexOf('platform_write(1,')));
    for (const change of stream.outputChanges ?? []) {
      expect(change.site).toMatchObject({file:'main.tower', start:write});
      expect(trace.calls).toContainEqual(expect.objectContaining({id:change.id, name:'platform_write',
        outputStart:change.outputStart, outputEnd:change.outputEnd}));
    }
    await expect(output.locator('mark.stdout-change')).toHaveText(ranges.map(([a,b]) => stdout.slice(a,b)));
    if (removal) {
      expect(stream.stdoutRemoval).toMatchObject(removal);
      const marker = page.locator('#execution-output + .stdout-removal');
      await expect(marker).toContainText((removal.end - removal.start) + ' bytes removed');
      await expect(marker).toHaveAttribute('title', `Previous stdout bytes [${removal.start}, ${removal.end})`);
    } else {
      expect(stream.stdoutRemoval).toBeFalsy();
      await expect(page.locator('#execution-output + .stdout-removal')).toHaveCount(0);
    }
    expect(trace).toMatchObject({revision:graph.id});
    if (stream.newSteps === 0) {
      expect(trace.rows).toEqual([]);
      await expect(editor.locator('.tw-executed')).toHaveCount(0);
      return;
    }
    expect(trace.rows.length).toBeGreaterThan(0);
    const read = Buffer.byteLength(source.slice(0, source.indexOf('platform_read(0,')));
    await expect.poll(() => editor.locator('.tw-executed').evaluateAll((marks, at) =>
      marks.some(mark => Number(mark.dataset.traceStart) <= at && at < Number(mark.dataset.traceEnd)), read))
      .toBe(trace.rows.some(row => row.span?.file === 'main.tower' && row.span.start <= read && read < row.span.end));
  }

  try {
    await openManualEditor(page);
    await project.selectOption('example:base64');
    await expect(toggle).toBeChecked();
    await page.locator('#build-targets summary').click();
    await page.locator('#trace-source').check();
    await page.locator('#build-targets summary').click();
    await paste(rot13);
    let graph = await run('cat', 'png');
    fresh(graph);
    for (const [stdin, stdout, ranges, removal] of [
      ['car', 'pne', [[2,3]]],
      ['car', 'pne', []],
      ['car!', 'pne!', [[3,4]]],
      ['ca', 'pn', [], {start:2,end:4}],
      ['car!', 'pne!', [[2,3],[3,4]]],
      ['ca', 'pn', [], {start:2,end:4}],
    ]) {
      const previous = graph;
      graph = await run(stdin, stdout);
      if (stdin === evidence.at(-2).stdin) expect(graph.stream.newSteps).toBe(0);
      else expect(graph.stream.newSteps).toBeGreaterThan(0);
      await repair(previous, graph, rot13, stdout, ranges, removal);
      if (stdin === 'car' && ranges.length)
        await page.screenshot({path:info.outputPath('base64-rot13-replacement.png')});
    }
    await page.screenshot({path:info.outputPath('base64-rot13-removal.png')});

    page.once('dialog', dialog => dialog.accept('Ordinary ROT13'));
    await page.locator('#new-project').click();
    await expect(toggle).not.toBeChecked();
    await paste(rot13);
    await run('cat', 'png', false);
    await setTemporal(true);
    graph = await run('cat', 'png');
    fresh(graph);
    await repair(graph, await run('car', 'pne'), rot13, 'pne', [[2,3]]);
    const pending = page.waitForEvent('download');
    await page.locator('#save').click();
    const archive = await pending;
    const saved = await downloadedProject(archive);
    expect(saved.files.find(file => file.path === 'main.tower').text).toBe(rot13);
    expect(saved.stdin).toBe('car');
    expect(saved.temporalInput).toBe(true);
    await project.selectOption('example:base64');
    await expect(toggle).toBeChecked();
    await expect.poll(sourceText).toBe(rot13);
    fresh(await run('cat', 'png'));
    await page.locator('#file').setInputFiles({name:archive.suggestedFilename(), mimeType:'application/zip',
      buffer:await readFile(await archive.path())});
    await expect(project.locator('option:checked')).toHaveText('Ordinary ROT13');
    await expect.poll(sourceText).toBe(rot13);
    await expect(input).toHaveValue('car');
    await expect(toggle).toBeChecked();
    fresh(await run('car', 'pne'));
    await page.screenshot({path:info.outputPath('ordinary-rot13-loaded.png')});

    await setTemporal(false);
    await run('car', 'pne', false);
    await setTemporal(true);
    fresh(await run('car', 'pne'));

    // At O0 the modulo checks still have a constant edge to a trap.
    // Switching letter classes must leave the three shared writes alive.
    await targets.click();
    await page.locator('#optimize').uncheck();
    await targets.click();
    graph = await run('1!?', '1!?');
    fresh(graph);
    const writes = () => Object.fromEntries(evidence.at(-1).replies.map(({backend,stream}) =>
      [backend,stream.effects.map(effect => effect.occurrence)]));
    const original = writes();
    for (const [stdin, stdout] of [['a!?','n!?'], ['A!?','N!?'], ['1!?','1!?']]) {
      const previous = graph;
      graph = await run(stdin, stdout);
      await repair(previous, graph, rot13, stdout, [[0,1]]);
      expect(writes()).toEqual(original);
    }
    await targets.click();
    await page.locator('#optimize').check();
    await targets.click();

    await setTemporal(false);
    await paste(cumulative);
    await run('123', '136', false);
    await run('124', '137', false);
    await setTemporal(true);
    graph = await run('123', '136');
    fresh(graph);
    let next = await run('223', '247');
    await repair(graph, next, cumulative, '247', [[0,1],[1,2],[2,3]]);
    graph = await run('224', '248');
    await repair(next, graph, cumulative, '248', [[2,3]]);

    const revised = cumulative.replace('var total: u8 = 0;', 'var total: u8 = 1;');
    await paste(revised);
    next = await run('224', '359');
    expect(next.streamKey).not.toBe(graph.streamKey);
    fresh(next);
    await repair(next, await run('225', '350'), revised, '350', [[2,3]]);

    await paste(numeric);
    graph = await run('PE', 'E', true, 1);
    fresh(graph);
    next = await run('QE', 'E', true, 1);
    await repair(graph, next, numeric, 'E', []);
    await repair(next, await run('LE', 'D', true, 1), numeric, 'D', [[0,1]]);
  } finally {
    await info.attach('whole-program-worker-replies.json',
      {body:JSON.stringify(evidence, null, 2), contentType:'application/json'});
  }
});

async function openTemporalProject(page, name, source) {
  await openManualEditor(page);
  page.once('dialog',dialog => dialog.accept(name));
  await page.locator('#new-project').click();
  const editor = page.getByRole('textbox',{name:'Tower source'});
  await editor.click();
  await editor.press('ControlOrMeta+a');
  await page.keyboard.insertText(source);
  await page.locator('#build-targets summary').click();
  for (const key of ['interpreter','fast','wasm']) await page.locator('#target-'+key).check();
  await page.locator('#whole-program-temporal').check();
  await page.locator('#build-targets summary').click();
}

test('blank project attributes short and clipped Base64 removals to the previous writes in every pane', {tag:'@desktop-only'}, async ({page}, info) => {
  test.setTimeout(120000);
  await page.addInitScript(() => {
    window.quartetTraces = {};
    window.quartetErrors = {};
    window.Worker = class extends Worker {
      constructor(...args) {
        super(...args);
        this.addEventListener('message',({data}) => {
          if (data.backend === 'fast' && typeof data.optimizedFoundation === 'string')
            window.quartetFoundation = data.optimizedFoundation;
          const error = data.error ?? (data.result?.status === 'error' ? data.result.error : undefined);
          if (error) window.quartetErrors[data.backend] = {revision:data.id,error};
          if (data.stream?.mode === 'wholeProgramTemporal' && data.result?.status === 'done')
            window.quartetTraces[data.backend] = data.trace;
        });
      }
    };
  });
  const source = (await readFile(new URL('../../../scaffolding/examples/base64/main.tower',import.meta.url),'utf8'))
    .replaceAll('encode_group','make_quartet');
  const writeCall = 'platform_write(1, bytes + offset, count - offset)';
  const start = Buffer.from(source).indexOf(writeCall);
  expect(start).toBeGreaterThanOrEqual(0);
  const writeSite = {file:'main.tower',start,end:start+Buffer.byteLength(writeCall)};
  function checkWriteSites(writes) {
    expect(writes.filter(({site}) => site?.file !== writeSite.file ||
      site.start !== writeSite.start || site.end !== writeSite.end)).toEqual([]);
  }
  await openTemporalProject(page,'Quartets',source);
  await page.locator('#build-targets summary').click();
  await page.getByLabel('Trace execution',{exact:true}).check();
  await page.locator('#build-targets summary').click();
  // Keep the middle edit out of phase with the seven-byte pattern. The
  // longer suffix reproduces 115 consecutive retirements at [568,1028).
  const prefix = 'catgogj'.repeat(60) + 'catdog';
  const original = prefix + 'erieornmoweirngl;asjnvdq' + 'catgogj'.repeat(45) + 'catdog';
  const shortened = original.slice(0,138) + original.slice(150);
  const versions = [
    [original,'fresh'], [shortened,'repair'], [shortened,'noop'], [original,'repair'],
    [original.slice(0,-12),'repair'], [original,'repair'], [prefix,'repair'], [prefix,'noop'],
  ];
  const evidence = {};
  let previousOutput = '';
  for (const [input,executionMode] of versions) {
    await page.locator('#program-input').fill(input);
    const previous = evidence.interpreter?.at(-1)?.revision ?? 0;
    const output = Buffer.from(input).toString('base64');
    await page.locator('#execute').click();
    for (const [backend,id] of Object.entries(panes)) {
      const pane = page.locator('#'+id);
      await expect.poll(async () => {
        const error = await page.evaluate(key => window.quartetErrors[key],backend);
        if (error && error.revision > previous) {
          const foundation = await page.evaluate(() => window.quartetFoundation);
          if (foundation) await info.attach('fast-foundation.tower',{body:foundation,contentType:'text/plain'});
          throw Error(backend+' revision '+error.revision+' rejected '+JSON.stringify(input)+': '+error.error);
        }
        return JSON.parse(await pane.getAttribute('data-stream'))?.revision ?? 0;
      },{timeout:45000}).toBeGreaterThan(previous);
      const receipt = JSON.parse(await pane.getAttribute('data-stream'));
      (evidence[backend] ??= []).push(receipt);
      expect(receipt).toMatchObject({mode,executionMode});
      checkWriteSites(receipt.outputChanges);
      if (previous) expect(receipt.previousRevision).toBe(previous);
      await page.getByLabel('Trace backend').selectOption(backend);
      // Read the worker trace and the visible editor in one turn. Only
      // distinct source ranges need to cross the browser boundary.
      const {revision,executed,painted} = await page.locator('#editor .cm-content').evaluate((element,key) => {
        const trace = window.quartetTraces[key];
        const executed = new Set();
        for (const {span} of trace.rows) {
          if (span?.file === 'main.tower' && span.start < span.end) executed.add(span.start+'-'+span.end);
        }
        const view = element.cmView.rootView.view;
        const spans = [];
        for (const decorations of view.state.facet(view.constructor.decorations)) {
          if (typeof decorations === 'function') continue;
          for (let mark = decorations.iter(); mark.value; mark.next()) {
            if (mark.value.spec.class !== 'tw-executed') continue;
            const attrs = mark.value.spec.attributes;
            spans.push(attrs['data-trace-start']+'-'+attrs['data-trace-end']);
          }
        }
        return {revision:trace.revision,executed:[...executed],painted:spans};
      },backend);
      expect(revision).toBe(receipt.revision);
      expect(executed.length === 0).toBe(executionMode === 'noop');
      expect(new Set(painted)).toEqual(new Set(executed));
      await expect(pane).toHaveJSProperty('textContent',output);
      const badges = pane.locator('..').locator('.stdout-removal');
      const removals = receipt.stdoutRemovals ?? [];
      await expect(badges).toHaveCount(removals.length);
      if (executionMode === 'noop') {
        expect(receipt.newSteps).toBe(0);
        expect(receipt.outputChanges).toEqual([]);
        await expect(pane.locator('mark')).toHaveCount(0);
      }
      if (executionMode === 'repair') {
        const changedBytes = [...output].flatMap((byte,i) => byte === previousOutput[i] ? [] : [i]);
        const ranges = receipt.outputChanges.flatMap(({outputStart,outputEnd}) =>
          Array.from({length:outputEnd-outputStart},(_,i) => outputStart+i));
        expect(ranges).toEqual(changedBytes);
        expect((await pane.locator('mark').allTextContents()).join('')).toBe(changedBytes.map(i => output[i]).join(''));
      }
      if (executionMode !== 'repair' || input === original) {
        expect(removals).toEqual([]);
        continue;
      }
      const start = output.length, end = previousOutput.length;
      const preview = previousOutput.slice(start,start+32);
      const clipped = end-start > 32;
      expect(removals).toMatchObject([{start,end,preview,clipped}]);
      await expect(badges).toHaveText([`${end-start} bytes removed · "${preview}"${clipped ? '…' : ''}`]);
      await expect(badges).toHaveAttribute('title',`Previous stdout bytes [${start}, ${end})`);
      const oldWrites = evidence[backend][0].outputChanges.filter(change => change.outputStart >= output.length);
      const count = input === prefix ? 115 : 4;
      expect(oldWrites).toHaveLength(count);
      expect(new Set(oldWrites.map(write => write.occurrence)).size).toBe(count);
      expect(oldWrites.filter(({occurrence}) => !Number.isSafeInteger(occurrence) || occurrence <= 0)).toEqual([]);
      const retired = removals[0].effects;
      expect(retired.map(effect => effect.ordinal)).toEqual(oldWrites.map(w => w.outputStart/4));
      if (input === prefix) {
        expect(removals[0]).toMatchObject({start:568,end:1028,displayStart:568,displayEnd:1028,
          preview:'ZXJpZW9ybm1vd2Vpcm5nbDthc2pudmRx',clipped:true});
      }
      checkWriteSites(retired);
      expect(retired.map(({start,end,occurrence}) => [start,end,occurrence])).toEqual(
        oldWrites.map(({outputStart,outputEnd,occurrence}) => [outputStart,outputEnd,occurrence]));
      await expect(badges).toHaveAttribute('data-occurrences',oldWrites.map(write => write.occurrence).join(' '));
    }
    previousOutput = output;
    await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
  }
  await info.attach('quartet-writes.json',{body:JSON.stringify(evidence),contentType:'application/json'});
});
