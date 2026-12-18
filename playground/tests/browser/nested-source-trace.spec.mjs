import {readFile} from 'node:fs/promises';
import {test, expect} from './worker-lifecycle.mjs';

const source = await readFile(new URL('../fixtures/nested_trace.tower', import.meta.url), 'utf8');
const bytes = Buffer.from(source);
const editorOffset = byte => bytes.subarray(0, byte).toString().length;

test('Graph distinguishes entered blocks from reached expressions in each invocation', {tag:'@mobile-only'}, async ({page}, info) => {
  test.setTimeout(90000);
  await page.addInitScript(() => {
    window.Worker = class extends Worker {
      constructor(...args) {
        super(...args);
        this.addEventListener('message', reply => {
          if (!reply.data?.trace) return;
          window.traceReceipt = reply.data.trace;
          const receive = this.onmessage;
          window.redeliverTrace = () => receive.call(this, reply);
        });
      }
    };
  });
  await page.goto('/playground/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#auto-execute').uncheck();
  await page.locator('#build-targets summary').click();
  await page.getByLabel('Trace execution', {exact:true}).check();
  await page.locator('#build-targets summary').click();
  const editor = page.getByRole('textbox', {name:'Tower source'});
  await page.locator('#editor').click({position:{x:60,y:20}});
  await editor.press('ControlOrMeta+a');
  await page.keyboard.insertText(source);
  await page.locator('#execute').click();
  await expect(page.locator('#execution-output')).toHaveText('11\n22\n', {timeout:60000});
  const picker = page.locator('#trace-call');
  await expect(picker).toBeVisible();
  const path = await page.locator('#filename').innerText();
  const trace = await page.evaluate(() => window.traceReceipt);
  const calls = trace.calls.filter(call => call.name === 'choose');
  expect(calls).toHaveLength(2);
  expect(trace.omitted).toBe(0);
  await info.attach('Graph receipt', {body:JSON.stringify(trace), contentType:'application/json'});

  for (const id of [calls[0].id, calls[1].id, 0]) {
    await picker.selectOption(String(id));
    await editor.scrollIntoViewIfNeeded();
    const marks = await editor.evaluate(el => {
      const view = el.cmView.rootView.view;
      return [...el.querySelectorAll('.tw-executed, .tw-entered')].map(mark => ({
        entry:mark.classList.contains('tw-entered'), start:+mark.dataset.traceStart, end:+mark.dataset.traceEnd,
        from:view.posAtDOM(mark, 0), to:view.posAtDOM(mark, mark.childNodes.length), title:mark.title,
      }));
    });
    const rows = trace.rows.filter(row => id === 0 || row.invocation === id);
    // This fixture's expressions fit on one line. Compare actual CodeMirror
    // positions and file bytes in both directions, including the zero-width entries.
    const actual = new Set(marks.map(m => [m.entry, m.start, m.end, m.from, m.to].join('/')));
    const expected = new Set();
    for (const row of rows) {
      for (const [entry, span] of [[false,row.span], [true,row.body]]) {
        if (span?.file !== path || (!entry && ['statement','address'].includes(row.event))) continue;
        expected.add([entry, span.start, span.end, editorOffset(span.start), editorOffset(entry ? span.start : span.end)].join('/'));
      }
    }
    expect(actual).toEqual(expected);
    for (const [literal, reached] of [['11', id !== calls[1].id], ['22', id !== calls[0].id],
                                      ['33', false], ['77', false], ['44', false]]) {
      const pos = source.indexOf(literal);
      expect(marks.some(m => m.from <= pos && pos < m.to), literal + ' in selection ' + id).toBe(reached);
    }
    const predicate = editor.locator('[data-trace-start="' + bytes.indexOf('x == 1') + '"]')
      .filter({hasText:'x == 1'});
    if (id !== calls[1].id) await expect(predicate).toHaveAttribute('title', /true · full 1/);
    if (id !== calls[0].id) await expect(predicate).toHaveAttribute('title', /false · full 1/);
    await editor.locator('.tw-entered').first().click();
    await expect(page.locator('#trace-detail')).toContainText('Entered true branch · full ' + (id ? 1 : 2));
  }

  await editor.press('ControlOrMeta+Home');
  await page.keyboard.insertText('// edit 🌍\n');
  await page.evaluate(() => window.redeliverTrace());
  await expect(page.locator('#source-trace')).toBeHidden();
  await expect(editor.locator('.tw-executed, .tw-entered')).toHaveCount(0);
  await page.locator('#execute').click();
  await expect(page.locator('#source-trace')).toBeVisible();
  expect(await page.evaluate(() => window.traceReceipt.revision)).toBeGreaterThan(trace.revision);
});
