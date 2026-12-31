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
    await expect.poll(() => page.evaluate(start => window.executionReplies.length - start, start), {timeout:30000}).toBe(3);
    const replies = await page.evaluate(start => window.executionReplies.slice(start), start);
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
  // A receipt reports its output edit as splices, like an input edit. A
  // removal deletes previous display bytes at its seam in the new output. A
  // changed run replaces previous bytes or is inserted, and unmarked bytes are
  // copied in order. A replaced byte must differ from the byte it replaces, so
  // an in-place repair marks exactly the bytes that changed. Returns the
  // previous offset of each new byte, or -1 for a changed byte.
  function spliceOrigins(before, after, receipt) {
    const changed = new Uint8Array(after.length);
    for (const {outputStart,outputEnd} of receipt.outputChanges) changed.fill(1,outputStart,outputEnd);
    const anchors = (receipt.outputRemovals ?? []).map(r => ({at:r.outputPosition,start:r.displayStart,end:r.displayEnd}));
    anchors.push({at:after.length,start:before.length,end:before.length});
    const origins = new Int32Array(after.length).fill(-1);
    let at = 0, old = 0;
    for (const anchor of anchors) {
      expect(anchor.at).toBeGreaterThanOrEqual(at);
      expect(anchor.start).toBeGreaterThanOrEqual(old);
      let replace = anchor.start-old;
      for (let i = at; i < anchor.at; i++) replace -= 1-changed[i];
      expect(replace,'previous bytes left for changed runs before '+anchor.at).toBeGreaterThanOrEqual(0);
      for (let i = at; i < anchor.at;) {
        if (!changed[i]) {
          if (after[i] !== before[old]) expect(after[i],`unmarked byte ${i} (previous ${old})`).toBe(before[old]);
          origins[i++] = old++;
          continue;
        }
        let end = i, kept;
        while (end < anchor.at && changed[end]) end++;
        for (kept = end; kept < anchor.at && !changed[kept];) kept++;
        const matches = r => after.subarray(end,kept).every((byte,k) => byte === before[old+r+k]);
        const most = Math.min(end-i,replace);
        const candidates = kept === anchor.at ? [replace] : [most,...Array.from({length:most},(_,k) => k)];
        const r = candidates.find(r => r <= end-i && matches(r));
        expect(r,`previous bytes replaced by changed run [${i}, ${end})`).toBeDefined();
        for (let k = 0; k < r; k++)
          if (after[i+k] === before[old+k]) expect(after[i+k],`replaced byte ${i+k}`).not.toBe(before[old+k]);
        old += r; replace -= r; i = end;
      }
      expect(old).toBe(anchor.start);
      old = anchor.end; at = anchor.at;
    }
    return origins;
  }
  // Display layout of a stdout-only write table, and the write behind each byte.
  function layout(effects, length) {
    let at = 0;
    const writes = effects.map((write,index) => ({...write,index,start:(at += write.length)-write.length,end:at}));
    expect(writes.every(write => write.stream === 1)).toBe(true);
    expect(at).toBe(length);
    const owner = new Int32Array(length);
    for (const write of writes) owner.fill(write.index,write.start,write.end);
    return {writes,owner};
  }
  // Every unmarked byte comes from a live write occurrence: the occurrence
  // that wrote its previous byte, still live at a shifted offset, or a write
  // the repair re-executed whose byte did not change.
  function provenance(origins, now, before) {
    const kept = [], reexecuted = [], wrong = [];
    const old = new Set(before.writes.map(write => write.occurrence));
    origins.forEach((j,i) => {
      if (j < 0) return;
      const write = now.writes[now.owner[i]], prior = before.writes[before.owner[j]];
      if (write.occurrence === prior.occurrence && i-write.start === j-prior.start) kept.push(i);
      else if (!old.has(write.occurrence)) reexecuted.push(i);
      else wrong.push([i,write.occurrence,j,prior.occurrence]);
    });
    expect(wrong).toEqual([]);
    return {kept,reexecuted};
  }
  const shortStart = 138/3*4, shortEnd = 150/3*4;
  let previousOutput = '', previousInput;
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
      const prior = evidence[backend]?.at(-1);
      (evidence[backend] ??= []).push(receipt);
      expect(receipt).toMatchObject({mode,executionMode});
      const now = layout(receipt.effects,output.length);
      checkWriteSites(receipt.outputChanges);
      for (const change of receipt.outputChanges) {
        expect(change.occurrence).toBe(now.writes[now.owner[change.outputStart]].occurrence);
      }
      if (previous) expect(receipt.previousRevision).toBe(previous);
      await page.getByLabel('Trace backend').selectOption(backend);
      // Read the worker trace and the visible editor in one turn. Only
      // distinct source ranges need to cross the browser boundary.
      const {revision,executed,painted,rowCount} = await page.locator('#editor .cm-content').evaluate((element,key) => {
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
        return {revision:trace.revision,executed:[...executed],painted:spans,rowCount:trace.rows.length};
      },backend);
      expect(revision).toBe(receipt.revision);
      expect(executed.length === 0).toBe(receipt.newSteps === 0);
      if (receipt.newSteps === 0) expect(rowCount).toBe(0);
      if (executionMode === 'fresh') expect(receipt.newSteps).toBeGreaterThan(0);
      expect(new Set(painted)).toEqual(new Set(executed));
      await expect(pane).toHaveJSProperty('textContent',output);
      const badges = pane.locator('..').locator('.stdout-removal');
      const seams = pane.locator('.stdout-removal-seam');
      const removals = receipt.stdoutRemovals ?? [];
      await expect(badges).toHaveCount(removals.length);
      if (executionMode === 'fresh') continue;
      expect(receipt.outputRemovals ?? []).toEqual(removals);
      await expect(pane.locator('mark')).toHaveText(receipt.outputChanges.map(c => output.slice(c.outputStart,c.outputEnd)));
      const before = layout(prior.effects,previousOutput.length);
      const origins = spliceOrigins(Buffer.from(previousOutput),Buffer.from(output),receipt);
      const {kept,reexecuted} = provenance(origins,now,before);
      // At an aligned tail deletion LLVM can rejoin directly at the old EOF.
      // Every remaining byte must then still belong to its original write.
      if (executionMode === 'repair' && receipt.newSteps === 0) {
        expect(backend).toBe('llvm');
        expect(previousInput.startsWith(input)).toBe(true);
        expect(input.length).toBeLessThan(previousInput.length);
        expect(receipt.reusedSteps).toBeGreaterThan(0);
        expect(removals).toHaveLength(1);
        expect(kept).toHaveLength(output.length);
      }
      if (executionMode === 'noop') {
        expect(receipt.newSteps).toBe(0);
        expect(receipt.outputChanges).toEqual([]);
        expect(removals).toEqual([]);
        expect(kept).toHaveLength(output.length);
        continue;
      }
      // Every removal lists the previous writes it retired, in order, and
      // none of them is live afterwards.
      const live = new Set(now.writes.map(write => write.occurrence));
      for (const [i,removal] of removals.entries()) {
        const {start,end,displayStart,displayEnd,outputPosition} = removal;
        expect([displayStart,displayEnd]).toEqual([start,end]);
        const preview = previousOutput.slice(start,Math.min(end,start+32)), clipped = end-start > 32;
        expect(removal).toMatchObject({preview,clipped});
        const oldWrites = before.writes.filter(write => write.start >= start && write.end <= end);
        expect(oldWrites.at(0)?.start).toBe(start);
        expect(oldWrites.at(-1)?.end).toBe(end);
        expect(new Set(oldWrites.map(write => write.occurrence)).size).toBe(oldWrites.length);
        expect(oldWrites.filter(({occurrence}) => !Number.isSafeInteger(occurrence) || occurrence <= 0)).toEqual([]);
        const retired = removal.effects;
        expect(retired.map(({start,end,occurrence,ordinal}) => [start,end,occurrence,ordinal])).toEqual(
          oldWrites.map(({start,end,occurrence,index}) => [start,end,occurrence,index]));
        checkWriteSites(retired);
        for (const effect of retired) expect(live.has(effect.occurrence)).toBe(false);
        const badge = badges.nth(i);
        await expect(badge).toHaveText(`${end-start} bytes removed${removals.length > 1 ? ` [${start}, ${end})` : ''} · "${preview}"${clipped ? '…' : ''}`);
        await expect(badge).toHaveAttribute('title',`Previous stdout bytes [${start}, ${end})`);
        await expect(badge).toHaveAttribute('data-occurrences',oldWrites.map(write => write.occurrence).join(' '));
      }
      // A removal inside the output marks its seam there without adding text.
      const inside = removals.filter(removal => removal.outputPosition < output.length);
      await expect(seams).toHaveCount(inside.length);
      expect(await seams.evaluateAll(nodes => nodes.map(node => {
        const range = document.createRange();
        range.setStart(node.closest('pre'),0);
        range.setEndBefore(node);
        return [range.toString().length,node.dataset.bytes,node.textContent];
      }))).toEqual(inside.map(r => [r.outputPosition,String(r.end-r.start),'']));
      if (input === original.slice(0,-12) || input === prefix) {
        // A tail removal is the same in every pane.
        expect(receipt.outputChanges).toEqual([]);
        expect(removals).toHaveLength(1);
        expect(removals[0]).toMatchObject({start:output.length,end:previousOutput.length,outputPosition:output.length});
        expect(removals[0].effects).toHaveLength(input === prefix ? 115 : 4);
      }
      if (input === prefix) {
        expect(removals[0]).toMatchObject({start:568,end:1028,displayStart:568,displayEnd:1028,
          preview:'ZXJpZW9ybm1vd2Vpcm5nbDthc2pudmRx',clipped:true});
      }
      if (backend === 'llvm' && (input === shortened || previousInput === shortened)) {
        // P4 on LLVM: the middle edit reruns as a splice and rejoins the old
        // run. Removing 12 input bytes removes the 4 writes at the seam and
        // changes nothing else; inserting them back adds 4 new writes.
        const removed = input === shortened;
        expect(receipt.outputChanges.map(c => [c.outputStart,c.outputEnd])).toEqual(
          removed ? [] : [[184,188],[188,192],[192,196],[196,200]]);
        expect(removals.map(r => [r.start,r.end,r.outputPosition,r.effects.length])).toEqual(
          removed ? [[shortStart,shortEnd,shortStart,4]] : []);
        expect(reexecuted).toEqual([]);
        expect(kept).toHaveLength(output.length-(removed ? 0 : shortEnd-shortStart));
        const added = now.writes.filter(write => !before.writes.some(old => old.occurrence === write.occurrence));
        expect(added.map(write => [write.start,write.end])).toEqual(removed ? [] : [[184,188],[188,192],[192,196],[196,200]]);
      }
    }
    previousOutput = output;
    previousInput = input;
    await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
  }
  await info.attach('quartet-writes.json',{body:JSON.stringify(evidence),contentType:'application/json'});
});
