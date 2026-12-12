import {readFile} from 'node:fs/promises';
import {expect, test} from './failure-diagnostics.mjs';
import {downloadedProject} from './project-helpers.mjs';

const rot13 = (await readFile(new URL('./whole-program-rot13.tower', import.meta.url), 'utf8')).replaceAll('\r\n', '\n');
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
          if (backend) requests.set(id, {backend, wholeProgramTemporal, streamKey, displayedStreamId,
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
  async function run(stdin, stdout, temporal = true) {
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
      expect(reply.entry).toBe('main.tower');
      expect(reply.source).toBe(source);
      const pane = page.locator('#' + panes[reply.backend]);
      await expect(pane).toHaveJSProperty('textContent', stdout);
      if (!temporal || reply.backend === 'llvm') {
        expect(reply.stream).toBeUndefined();
        await expect(pane.locator('mark.stdout-change')).toHaveCount(0);
      } else if (reply.backend === 'fast') {
        expect(reply.stream).toMatchObject({mode,backend:'fast',revision:reply.id,bytes:Buffer.byteLength(stdout)});
        expect(JSON.parse(await pane.getAttribute('data-stream'))).toEqual(reply.stream);
        const marks = await pane.locator('mark.stdout-change').evaluateAll(nodes =>
          nodes.map(mark => ({text:mark.textContent,occurrence:Number(mark.dataset.occurrence)})));
        expect(marks).toEqual(reply.stream.outputChanges.map(({outputStart,outputEnd,occurrence}) =>
          ({text:stdout.slice(outputStart,outputEnd),occurrence})));
        const sourceBytes = Buffer.from(source);
        for (const {site} of [...reply.stream.outputChanges,...reply.stream.stdoutRemovals.flatMap(group => group.effects)]) {
          expect(site?.file).toBe('main.tower');
          expect(sourceBytes.subarray(site.start,site.end).toString()).toMatch(/^platform_write\(1, &(byte|digit), 1\)$/);
        }
      }
      if (temporal && reply.backend === 'llvm')
        expect(reply.streamStatus).toBe('Full run · no temporal output receipt');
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
      displayBytes:Buffer.byteLength(stdout), reads:Buffer.byteLength(stdin) + 1, writes:stdout.length});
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
    const read = Buffer.byteLength(source.slice(0, source.indexOf('platform_read(0, &byte, 1)')));
    await expect.poll(() => editor.locator('.tw-executed').evaluateAll((marks, at) =>
      marks.some(mark => Number(mark.dataset.traceStart) <= at && at < Number(mark.dataset.traceEnd)), read))
      .toBe(trace.rows.some(row => row.span?.file === 'main.tower' && row.span.start <= read && read < row.span.end));
  }

  try {
    await page.goto('/');
    await expect(page.locator('#status')).toContainText('Complete');
    await page.locator('#auto-execute').uncheck();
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
  } finally {
    await info.attach('whole-program-worker-replies.json',
      {body:JSON.stringify(evidence, null, 2), contentType:'application/json'});
  }
});
