import {readFile, writeFile} from 'node:fs/promises';
import {test, expect} from './worker-lifecycle.mjs';
import {importLegacyScript, savedProject, selectDocument} from './project-helpers.mjs';

const source = await readFile(new URL('../fixtures/repair_trace.tower', import.meta.url), 'utf8');
const bytes = Buffer.from(source);
const editorOffset = byte => bytes.subarray(0, byte).toString().length;
const path = 'scripts/score.tower';

test('a retained script shows Graph operations from the current input repair', {tag:'@desktop-only'}, async ({page}, info) => {
  test.setTimeout(120000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  await page.addInitScript(() => {
    window.Worker = class extends Worker {
      constructor(...args) {
        super(...args);
        this.addEventListener('message', reply => {
          const receipt = reply.data?.result?.script?.receipt;
          if (receipt?.trace) {
            window.historyReceipt = receipt;
            if (receipt.action === 'Input repair' && receipt.entries) {
              const receive = this.onmessage;
              window.redeliverRepair = () => receive.call(this, reply);
            }
          }
        });
      }
    };
  });
  await page.goto('/playground/');
  await expect(page.locator('#status')).toContainText('Complete');
  await importLegacyScript(page);
  const host = page.locator('#execution-output'), input = page.locator('#program-input');
  const status = page.locator('#trace-status'), guest = page.locator('#script-result');
  await expect(host).toHaveText('Host started\n', {timeout:30000});
  await expect(guest).toContainText('value 21');
  await selectDocument(page, path);
  const editor = page.getByRole('textbox', {name:'Tower source'});
  await editor.click();
  await editor.press('ControlOrMeta+a');
  await page.keyboard.insertText(source);
  await expect(guest).toContainText('value 22');
  await page.locator('#build-targets summary').click();
  await page.locator('#trace-source').check();
  await page.locator('#build-targets summary').click();
  const snapshots = [];
  async function check(mode, entries, value, name) {
    await expect(guest).toContainText('value ' + value + ' · ' + entries + ' guest entr');
    const picker = page.locator('#trace-call');
    await expect(picker).toBeVisible();
    const receipt = await page.evaluate(() => window.historyReceipt);
    const {trace} = receipt;
    await expect(status).toContainText('Revision ' + trace.revision + ' · recorded calls ' + trace.calls.length);
    expect(receipt.entries).toBe(entries);
    expect(trace.calls.filter(call => !call.parent)).toHaveLength(entries);
    expect(trace.calls.map(call => call.mode)).toEqual(Array(entries * 3).fill(mode));
    expect(trace.omitted).toBe(0);
    if (entries) {
      expect(trace.calls.map(call => call.name)).toEqual(['script_entry','choose','choose']);
      const inner = bytes.indexOf('x == 17');
      expect(trace.rows.filter(row => row.span?.file === path && row.span.start === inner &&
        ['true','false'].includes(row.event)).map(row => [row.invocation,row.event,row.count]))
        .toEqual([[2,mode === 'full' ? 'false' : 'true',1],[3,'false',1]]);
    } else expect(trace.rows).toEqual([]);
    const selections = [];
    for (const id of [0, ...trace.calls.map(call => call.id)]) {
      await picker.selectOption(String(id));
      const marks = await editor.evaluate(el => {
        const view = el.cmView.rootView.view;
        return [...el.querySelectorAll('.tw-executed,.tw-entered')].map(m => ({
          start:+m.dataset.traceStart, end:+m.dataset.traceEnd, entry:m.classList.contains('tw-entered'),
          from:view.posAtDOM(m,0), to:view.posAtDOM(m,m.childNodes.length), title:m.title,
        }));
      });
      const expected = new Map();
      for (const row of trace.rows.filter(row => !id || row.invocation === id)) {
        if (['statement','address'].includes(row.event)) continue;
        for (const [entry,span] of [[false,row.span],[true,row.body]]) {
          if (span?.file !== path) continue;
          const key = [entry,span.start,span.end].join('/');
          const counts = expected.get(key) ?? new Map();
          const label = entry ? 'Entered ' + row.event + ' branch' : row.event;
          counts.set(label,(counts.get(label) ?? 0) + row.count);
          expected.set(key,counts);
        }
      }
      expect(new Set(marks.map(m => [m.entry,m.start,m.end].join('/')))).toEqual(new Set(expected.keys()));
      for (const [key, counts] of expected) {
        const parts = marks.filter(m => [m.entry,m.start,m.end].join('/') === key);
        const {entry,start,end} = parts[0];
        expect(Math.min(...parts.map(m => m.from))).toBe(editorOffset(start));
        expect(Math.max(...parts.map(m => m.to))).toBe(editorOffset(entry ? start : end));
        for (const [label,count] of counts) expect(parts[0].title.split('\n')).toContain(label + ' · full ' +
          (mode === 'full' ? count : 0) + ' · replay ' + (mode === 'replay' ? count : 0));
      }
      for (const literal of ['33',...(id === trace.calls[2]?.id ? ['22'] : [])]) {
        const at = source.indexOf('return ' + literal) + 7;
        expect(marks.some(m => m.from <= at && at < m.to)).toBe(false);
      }
      selections.push({id,marks});
    }
    snapshots.push({name,receipt,selections});
    await writeFile(info.outputPath('repair.json'),JSON.stringify(snapshots));
    return trace.revision;
  }
  await check('full',1,22,'recorded P0');
  await host.evaluate(el => {window.committedStdout = el.firstChild;});
  await input.fill('Q0');
  await expect(guest).toContainText('Input repair');
  const marked = await check('replay',1,33,'observed Q0');
  await input.fill('Q1');
  await expect(guest).toContainText('0 guest entries');
  const empty = await check('replay',0,33,'unobserved Q1');
  expect(empty).toBeGreaterThan(marked);
  await page.evaluate(() => window.redeliverRepair());
  await expect(status).toContainText('Revision ' + empty);
  await expect(editor.locator('.tw-executed,.tw-entered')).toHaveCount(0);
  await input.focus();
  await input.press('ControlOrMeta+a');
  await page.keyboard.insertText('Q1');
  await expect.poll(() => page.evaluate(() => window.historyReceipt.trace.revision)).toBeGreaterThan(empty);
  await check('replay',0,33,'unchanged Q1');
  const retained = await host.textContent();
  expect(await host.evaluate(el => el.firstChild === window.committedStdout)).toBe(true);
  await expect.poll(async () => {
    const project = await savedProject(page);
    return [project?.active, project?.stdin];
  }).toEqual([path, 'Q1']);
  await page.reload();
  // Reopening the selected guest records its saved input in a new script worker.
  await expect(page.locator('#filename')).toHaveText(path);
  await expect(input).toHaveValue('Q1');
  await expect(guest).toContainText('value 33 · 1 guest entry', {timeout:30000});
  await selectDocument(page, 'browser_host.tower');
  await page.locator('#execute').click();
  await expect(host).toHaveText(retained);
  expect(errors).toEqual([]);
});
