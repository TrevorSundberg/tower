import {readFile} from 'node:fs/promises';
import {test, expect} from './worker-lifecycle.mjs';
import {newProject} from '../../src/projects.mjs';
import {exportProject} from '../../src/project-archive.mjs';
import {savedProject} from './project-helpers.mjs';

// scaffolding/tests/whole_program_dynamic_fixture.tower: ROT13 with the
// rotation in a dynamic import. Whole-program Temporal repairs input edits,
// including ones that change the length, and a source edit in the dynamic
// module starts a fresh recording. Every result matches a fresh run of the same
// program and input, in output and in the recorded history. Per-call recording
// stays on: it cannot replay a program that reads stdin, so the program runs in
// whole-program Temporal.
const tests = new URL('../../../scaffolding/tests/', import.meta.url);
const panes = ['execution-output', 'fast-output', 'llvm-output'];
const rotate = (text, by) => text.replace(/[a-z]/g, c => String.fromCharCode(97 + (c.charCodeAt(0) - 97 + by) % 26))
  .replace(/[A-Z]/g, c => String.fromCharCode(65 + (c.charCodeAt(0) - 65 + by) % 26));
// The parts of a receipt that describe the recorded history, not how it was made.
const history = receipt => ({bytes:receipt.bytes, reads:receipt.reads, writes:receipt.writes, displayBytes:receipt.displayBytes});

test('whole-program Temporal repairs a program with a dynamic import', {tag:'@desktop-only'}, async ({page}) => {
  test.setTimeout(240000);
  await page.goto('/playground/');
  await expect(page.locator('#status')).toContainText('Complete');
  const main = await readFile(new URL('whole_program_dynamic_fixture.tower', tests), 'utf8');
  const rules = await readFile(new URL('whole_program_dynamic/rules.tower', tests), 'utf8');
  const project = newProject('Dynamic ROT13', (await savedProject(page)).builtins,
    [{path:'main.tower', text:main}, {path:'whole_program_dynamic/rules.tower', text:rules}]);
  project.temporalInput = true;
  project.stdin = 'cat';
  await page.locator('#file').setInputFiles({name:'dynamic.zip', mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  await expect(page.locator('#filename')).toHaveText('main.tower');
  await expect(page.locator('#record-script')).toBeChecked();
  const receipts = () => Promise.all(panes.map(async id => JSON.parse(await page.locator('#' + id).getAttribute('data-stream') ?? 'null')));
  // Wait until every pane shows this run's output and receipt.
  async function settled(stdout, mode, previous) {
    for (const id of panes) await expect(page.locator('#' + id)).toHaveJSProperty('textContent', stdout, {timeout:30000});
    await expect.poll(async () => (await receipts()).every(receipt => receipt?.mode === 'wholeProgramTemporal'
      && receipt.executionMode === mode && receipt.revision !== previous?.[0]?.revision), {timeout:30000}).toBe(true);
    await expect(page.locator('#execution-status')).toHaveText(/backends match/, {timeout:30000});
    return receipts();
  }
  // A fresh recording of the displayed program and input: turning whole-program
  // Temporal off and on again starts a new session.
  async function fresh(stdout) {
    const targets = page.locator('#build-targets summary');
    await targets.click();
    await page.locator('#whole-program-temporal').uncheck();
    await targets.click();
    for (const id of panes) await expect(page.locator('#' + id)).toHaveJSProperty('textContent', stdout, {timeout:30000});
    await targets.click();
    await page.locator('#whole-program-temporal').check();
    await targets.click();
    return settled(stdout, 'fresh');
  }
  async function edit(stdin, by) {
    await page.locator('#program-input').fill(stdin);
    return rotate(stdin, by);
  }

  let previous = await settled(rotate('cat', 13), 'fresh');
  for (const [stdin, change] of [['car', 'same length'], ['car!aS', 'longer'], ['cS', 'shorter']]) {
    const stdout = await edit(stdin, 13);
    const repaired = await settled(stdout, 'repair', previous);
    for (const receipt of repaired) expect(receipt.retained, change).toBe(true);
    const recorded = await fresh(stdout);
    expect(repaired.map(history), change).toEqual(recorded.map(history));
    previous = recorded;
  }

  // A source edit in the dynamic module records the new program afresh.
  await page.locator('#file-tree button[data-path="whole_program_dynamic/rules.tower"]').click();
  const editor = page.getByRole('textbox', {name:'Tower source'});
  await editor.click();
  await editor.press('ControlOrMeta+a');
  await page.keyboard.insertText(rules.replaceAll('+ 13', '+ 1'));
  const edited = await settled(rotate('cS', 1), 'fresh', previous);
  expect(edited.map(history)).toEqual((await fresh(rotate('cS', 1))).map(history));
  // Input edits repair the edited program too.
  const stdout = await edit('cats', 1);
  const repaired = await settled(stdout, 'repair', edited);
  expect(repaired.map(history)).toEqual((await fresh(stdout)).map(history));
});

// Per-call recording of the same dynamic module. Its inputs are the calls'
// arguments: an edit replays only the rows whose calls changed, rows can come
// and go, and a source edit in the module replays every row that called it.
// Each result matches a fresh recording, which Execute starts.
test('per-call recording replays a dynamic module after input and source edits', {tag:'@desktop-only'}, async ({page}) => {
  test.setTimeout(240000);
  await page.goto('/playground/');
  await expect(page.locator('#status')).toContainText('Complete');
  const rules = await readFile(new URL('whole_program_dynamic/rules.tower', tests), 'utf8');
  const host = calls => 'import tower;\nimport dynamic whole_program_dynamic.rules;\n\n' + calls.map(c => `print(rules.rotate(${c}));\n`).join('');
  const project = newProject('Recorded ROT13', (await savedProject(page)).builtins,
    [{path:'main.tower', text:host([97, 98, 99])}, {path:'whole_program_dynamic/rules.tower', text:rules}]);
  await page.locator('#file').setInputFiles({name:'recorded.zip', mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  await expect(page.locator('#filename')).toHaveText('main.tower');
  await expect(page.locator('#record-script')).toBeChecked();
  const editor = page.getByRole('textbox', {name:'Tower source'});
  const rows = id => page.locator('#' + id + ' > span').evaluateAll(spans => spans.map(span =>
    ({text:span.textContent, entries:Number(span.dataset.entries), reused:span.dataset.reused === 'true'})));
  // Every pane shows the expected rows, then the same text as a fresh recording.
  async function check(values, reused) {
    const stdout = values.map(v => v + '\n').join('');
    for (const id of panes) {
      await expect(page.locator('#' + id)).toHaveJSProperty('textContent', stdout, {timeout:30000});
      await expect.poll(async () => (await rows(id)).map(row => row.reused), {timeout:30000}).toEqual(reused);
    }
    await expect(page.locator('#execution-status')).toHaveText(/backends match/, {timeout:30000});
    await page.locator('#execute').click();
    for (const id of panes) {
      await expect.poll(async () => (await rows(id)).map(row => row.reused), {timeout:30000}).toEqual(values.map(() => false));
      await expect(page.locator('#' + id)).toHaveJSProperty('textContent', stdout);
    }
    await expect(page.locator('#execution-status')).toHaveText(/backends match/, {timeout:30000});
  }
  async function edit(path, text) {
    await page.locator(`#file-tree button[data-path="${path}"]`).click();
    await editor.click();
    await editor.press('ControlOrMeta+a');
    await page.keyboard.insertText(text);
  }
  const by13 = c => 97 + (c - 97 + 13) % 26, by1 = c => 97 + (c - 97 + 1) % 26;
  await check([97, 98, 99].map(by13), [false, false, false]);
  await edit('main.tower', host([97, 120, 99]));
  await check([97, 120, 99].map(by13), [true, false, true]);
  await edit('main.tower', host([97, 120, 99, 100]));
  await check([97, 120, 99, 100].map(by13), [true, true, true, false]);
  await edit('main.tower', host([97, 120]));
  await check([97, 120].map(by13), [true, true]);
  await edit('whole_program_dynamic/rules.tower', rules.replaceAll('+ 13', '+ 1'));
  await check([97, 120].map(by1), [false, false]);
});
