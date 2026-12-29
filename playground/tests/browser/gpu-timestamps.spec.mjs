import {readFile} from 'node:fs/promises';
import {test, expect} from './failure-diagnostics.mjs';
import {outputText} from './output-text.mjs';
import {revealDiagnostics} from './project-helpers.mjs';

// The shared timed indirect fixture runs unchanged on native Vulkan and here.
// Both device profiles measure on the same physical adapter.
test.describe.configure({lock:'graphics-adapter'});

if (process.platform === 'linux') {
  test.use({launchOptions: async ({launchOptions}, use) => {
    await use({args:['--enable-webgpu-developer-features', '--use-angle=vulkan', '--enable-features=Vulkan', '--disable-vulkan-surface'], ...launchOptions});
  }});
}

const fixture = new URL('../../../scaffolding/tests/gpu_timestamps/timed_indirect.tower', import.meta.url);

// The graphics examples live in the archived regression catalog, as in
// archived-graphics.mjs. Importing that module would also register its Pong test.
test.beforeEach(async ({context}) => {
  await context.route('**/examples.json', async route => {
    const current = await route.fetch(), archive = await route.fetch({url:new URL('./archived-examples.json', route.request().url()).href});
    if (!current.ok() || !archive.ok()) throw Error('Missing published regression catalog');
    await route.fulfill({json:[...await current.json(), ...(await archive.json()).map(({archived, ...project}) => project)]});
  });
});

test('the indirect example reports ordered GPU timestamps around its passes', {tag:'@desktop-only'}, async ({page}, info) => {
  test.setTimeout(120000);
  await page.goto('/playground/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#project-kind').selectOption('example:gpu_indirect');
  await expect(page.locator('#filename')).toHaveText('main.tower');
  await expect.poll(() => outputText(page, 'editor')).toContain('draw_triangle');
  await expect(page.locator('#graphics-canvas')).toBeVisible();
  const adapter = await page.evaluate(async () => {
    const adapter = await navigator.gpu?.requestAdapter();
    if (!adapter) return null;
    const {vendor, architecture, device, description, isFallbackAdapter} = adapter.info;
    return {vendor, architecture, device, description, isFallbackAdapter, timestamps:adapter.features.has('timestamp-query')};
  });
  expect(adapter, 'WebGPU adapter').not.toBeNull();
  info.annotations.push({type:'timestamp-adapter', description:JSON.stringify(adapter)});

  // Let the stock project finish its automatic run before replacing its source.
  await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy', 'false', {timeout:45000});
  await expect(page.locator('#project-output')).toContainText(/^3 vertices · 720 × 450/, {timeout:45000});
  const source = await readFile(fixture, 'utf8') + '\nrecord_timed_indirect();\n';
  await page.locator('#editor').click({position:{x:50,y:15}});
  await page.keyboard.press('ControlOrMeta+a');
  await page.keyboard.insertText(source);
  await revealDiagnostics(page);
  // Source edits leave the project dirty until the user requests a run. Keep
  // this contract check deterministic instead of relying on auto-execution.
  await page.locator('#execute').click();
  // The edited program either reports its timestamps or a named refusal.
  await expect(page.locator('#project-output')).toContainText(/timestamps |timestamp-query|rror|ailed/, {timeout:60000});
  await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy', 'false', {timeout:45000});
  const output = await page.locator('#project-output').innerText();
  if (!adapter.timestamps) {
    // The provider refuses instead of silently skipping the timestamp set.
    expect(output).toContain('WebGPU device lacks timestamp-query');
    return;
  }
  const match = output.match(/^3 vertices · 720 × 450 · 4 timestamps (\d+) (\d+) (\d+) (\d+) ns/);
  expect(match, output).not.toBeNull();
  const ticks = match.slice(1, 5).map(BigInt);
  for (let i = 1; i < ticks.length; ++i) expect(ticks[i] >= ticks[i - 1], 'timestamp ' + i + ' follows ' + (i - 1)).toBe(true);
  expect(ticks[3] > 0n, 'the render pass ended at a nonzero time').toBe(true);
  info.annotations.push({type:'timestamps-ns', description:ticks.join(' ')});
});
