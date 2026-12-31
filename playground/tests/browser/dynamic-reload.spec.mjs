import {test, expect} from './worker-lifecycle.mjs';
import {pasteEditorText} from './project-helpers.mjs';
import {outputText} from './output-text.mjs';

// scaffolding/examples/dynamic_reload in the Playground, with the checks of
// scaffolding/tests/dynamic_reload_driver.tower: edits to rules.tower reach the
// running WebAssembly program, which reloads them.
const original = 'return calls * 1000 + 1;';

async function openReload(page, environment = []) {
  // The example prints a score every 20 ms for 30 s. A test on a slow computer needs longer, and
  // fewer lines, because the page keeps the first 64 KiB of an output.
  await page.context().route('**/examples.json', async route => {
    const examples = await (await route.fetch()).json();
    const main = examples.find(({id}) => id === 'example:dynamic_reload').files.find(({path}) => path === 'main.tower');
    const text = main.text.replace('0 .. 1500', '0 .. 1000000').replace('usleep(20000)', 'usleep(50000)');
    expect(text).toContain('0 .. 1000000'); expect(text).toContain('usleep(50000)');
    main.text = text;
    await route.fulfill({json:examples});
  });
  const preference = await page.addInitScript(() => localStorage.setItem('tower-project-selected-v1', 'example:dynamic_reload'));
  const query = environment.map(item => 'env=' + encodeURIComponent(item)).join('&');
  try { await page.goto('/playground/' + (query ? '?' + query : '')); } finally { await preference.dispose(); }
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#build-targets summary').click();
  for (const box of await page.locator('#target-options input').all())
    await box.setChecked(await box.getAttribute('id') === 'target-wasm');
  await page.locator('#build-targets summary').click();
  await page.locator('#file-tree button[data-path="rules.tower"]').click();
  await expect.poll(() => outputText(page, 'editor')).toContain(original);
  // The program's module variable keeps per-call recording out, so the program runs live.
  await expect(page.locator('#llvm-output')).toContainText('1001\n');
  await expect(page.locator('#record-script')).toBeChecked();
}

const output = page => page.locator('#llvm-output').textContent();
const scores = text => text.split('\n').filter(line => /^\d+$/.test(line)).map(Number);

// Save a new rules.tower: the milliseconds until a score ending in ending
// appears, and the scores before it.
async function save(page, text, ending) {
  const before = scores(await output(page));
  const started = await page.evaluate(() => performance.now());
  await page.locator('#editor .cm-content').focus();
  await page.keyboard.press('ControlOrMeta+a');
  await pasteEditorText(page.locator('#editor .cm-content'), text);
  if (ending === undefined) return {before, started};
  const seen = await page.waitForFunction(({count, ending}) => {
    const values = document.querySelector('#llvm-output').textContent.split('\n').filter(line => /^\d+$/.test(line)).map(Number);
    return values.slice(count).some(value => value % 1000 === ending) && performance.now();
  }, {count:before.length, ending}, {polling:'raf'});
  const latency = await seen.jsonValue() - started;
  // The same program runs the edit: its module counter continues.
  const after = scores(await output(page)).slice(before.length).find(value => value % 1000 === ending);
  expect(Math.floor(after / 1000)).toBeGreaterThan(Math.floor(before.at(-1) / 1000));
  return {before, latency};
}

for (const tier of ['all', 'fast']) {
  test(`a running program reloads its dynamic import, ${tier} tiers`, {tag:'@desktop-only'}, async ({page}) => {
    await openReload(page, tier === 'fast' ? ['TOWER_DYNAMIC_TIER=fast'] : []);
    const source = await outputText(page, 'editor');
    const text = body => source.replace(original, body);
    await expect(page.locator('#llvm-output')).toContainText('watching for changes; startup compile');
    const latencies = [];

    const first = await save(page, text('return calls * 1000 + 2;'), 2);
    latencies.push(first.latency);
    await expect(page.locator('#llvm-output')).toContainText('reloaded');
    if (tier === 'all') {
      await expect(page.locator('#llvm-output')).toContainText('optimized');
      const log = await output(page);
      expect(log.indexOf('reloaded')).toBeLessThan(log.indexOf('optimized'));
    }

    // A syntax error keeps the running code and reports file:line:col.
    const broken = await save(page, text('return calls * 1000 + 3'));
    await expect(page.locator('#llvm-output')).toContainText(/rules\.tower:\d+:\d+/);
    const kept = scores(await output(page)).length;
    await expect.poll(async () => scores(await output(page)).length).toBeGreaterThan(kept + 5);
    expect(scores(await output(page)).slice(broken.before.length).every(value => value % 1000 === 2)).toBe(true);

    // The fix reloads.
    const fixed = await save(page, text('return calls * 1000 + 4;'), 4);
    latencies.push(fixed.latency);
    const again = await save(page, text('return calls * 1000 + 5;'), 5);
    latencies.push(again.latency);

    // A parameter type change needs a restart.
    await save(page, text('return calls * 1000 + 5;').replace('fn score(frame: i32)', 'fn score(frame: i64)'));
    await expect(page.locator('#llvm-output')).toContainText('Restart needed');
    // Across the repair and the next edit the same global keeps incrementing.
    // A late native build for an earlier edit must never bring its score back.
    const live = scores(await output(page));
    expect(live.every((value, i) => Math.floor(value / 1000) === i + 1)).toBe(true);
    const latest = live.findIndex(value => value % 1000 === 5);
    expect(latest).toBeGreaterThanOrEqual(again.before.length);
    expect(live.slice(latest).every(value => value % 1000 === 5)).toBe(true);

    const sorted = [...latencies].sort((a, b) => a - b);
    console.log(`dynamic_reload, Chromium ${tier}: save-to-output latency ${latencies.map(Math.round).join(', ')} ms; median ${Math.round(sorted[1])} ms`);
  });
}

test('TOWER_DYNAMIC=0 never reloads', {tag:'@desktop-only'}, async ({page}) => {
  await openReload(page, ['TOWER_DYNAMIC=0']);
  const source = await outputText(page, 'editor');
  const {before} = await save(page, source.replace(original, 'return calls * 1000 + 2;'));
  await expect.poll(async () => scores(await output(page)).length).toBeGreaterThan(before.length + 50);
  const log = await output(page);
  expect(scores(log).every(value => value % 1000 === 1)).toBe(true);
  expect(log).not.toContain('reloaded');
  expect(log).not.toContain('watching');
});
