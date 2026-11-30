import {test, expect} from '@playwright/test';
import png from 'pngjs';
import {loadPerspectiveReference, renderPerspectiveReference} from './perspective-reference.mjs';
import {observePendingDraw} from './pending-graphics-draw.mjs';
import {outputText} from './output-text.mjs';
import {revealDiagnostics} from './project-helpers.mjs';

// Use native Vulkan for WebGPU and canvas presentation in Headless Shell.
// The offscreen compositor does not need an X display or a window surface.
if (process.platform === 'linux') {
  test.use({launchOptions: async ({launchOptions}, use) => {
    await use({args:['--use-angle=vulkan', '--enable-features=Vulkan', '--disable-vulkan-surface'], ...launchOptions});
  }});
}

async function select(page, id) {
  await page.locator('#project-kind').selectOption('example:' + id);
  await expect(page.locator('#filename')).toHaveText('main.tower');
  await expect(page.getByRole('textbox', {name:'Tower source'})).toContainText(
    {shader_indirect:'draw_triangle', shader_vertex_color:'swap_colors', shader_perspective:'vertex_one_red'}[id]);
  await expect(page.locator('#graphics-canvas')).toBeVisible();
}

async function changeSource(page, before, after) {
  const text = await outputText(page, 'editor');
  expect(text).toContain(before);
  await page.locator('#editor').click({position:{x:50,y:15}});
  await page.keyboard.press('ControlOrMeta+a');
  await page.keyboard.insertText(text.replace(before, after));
  await revealDiagnostics(page);
}

function editorGraphicsState() {
  const canvas = document.querySelector('#graphics-canvas');
  const info = canvas?.getContext('webgpu')?.getConfiguration()?.device.adapterInfo;
  const configuredAdapter = info ? {vendor:info.vendor, architecture:info.architecture,
    isFallbackAdapter:info.isFallbackAdapter, device:info.device, description:info.description} : null;
  return {status:document.querySelector('#execution-status')?.innerText, configuredAdapter,
    output:document.querySelector('#project-output')?.innerText};
}

// The stock reporter prints an inline text attachment on failure, even when
// CI skips archiving. Read the current canvas; an earlier draw may have retired.
test.afterEach(async ({page}, info) => {
  if (info.status !== info.expectedStatus && !page.isClosed()) {
    const state = await page.evaluate(editorGraphicsState);
    await info.attach('editor graphics', {body:JSON.stringify(state)});
  }
});

async function checkPresentedDevice(canvas) {
  const page = canvas.page();
  await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy', 'false', {timeout:45000});
  const {output, configuredAdapter:adapter} = await page.evaluate(editorGraphicsState);
  expect(output).toMatch(/^\d+ vertices · /);
  test.info().annotations.push({type:'presented-adapter', description:JSON.stringify(adapter)});
  expect(adapter, 'completed draw requires a configured nonfallback canvas device').toMatchObject({isFallbackAdapter:false});
}

async function checkPixels(canvas, points, colors) {
  await checkPresentedDevice(canvas);
  await expect.poll(async () => {
    const {width, height, data} = png.PNG.sync.read(await canvas.screenshot({scale:'css'}));
    return points.map(([x,y]) => {
      const offset = 4 * (Math.floor(y * height) * width + Math.floor(x * width));
      return data.subarray(offset, offset + 4).toString('hex');
    });
  }, {timeout:45000}).toEqual(colors);
}

test('graphics projects diagnose an unavailable WebGPU adapter in the playground', async ({page}) => {
  test.setTimeout(120000);
  await page.addInitScript(() => Object.defineProperty(navigator, 'gpu', {value:undefined}));
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#auto-execute').uncheck();
  for (const id of ['shader_indirect', 'shader_vertex_color', 'shader_perspective']) {
    await select(page, id);
    await page.locator('#execute').click();
    await expect(page.locator('#project-output')).toHaveText('WebGPU adapter unavailable', {timeout:45000});
    await expect(page.locator('#execution-status')).toHaveText('Failed');
    await expect(page.locator('#project-kind')).toBeEnabled();
    await expect(page).toHaveURL(new URL('/', page.url()).href);
  }
});

test('perspective project reports adapter refusal after compilation', async ({page}) => {
  await page.addInitScript(() => Object.defineProperty(navigator, 'gpu', {value:{requestAdapter:async () => null}}));
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#auto-execute').uncheck();
  await select(page, 'shader_perspective');
  await page.locator('#execute').click();
  await expect(page.locator('#project-output')).toHaveText('WebGPU adapter unavailable');
  await expect(page.locator('#execution-status')).toHaveText('Failed');
});

test('edited Tower draws appear on the shared canvas', async ({page}, info) => {
  test.setTimeout(240000);
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#auto-execute').uncheck();
  const canvas = page.locator('#graphics-canvas');
  const execute = page.locator('#execute');
  const clear = '112233ff';
  await select(page, 'shader_indirect');
  await execute.click();
  const triangle = [[0.25,0.25],[0.75,0.75]];
  await checkPixels(canvas, triangle, ['f59136ff', clear]);
  await changeSource(page, 'first_vertex: u32 = 0', 'first_vertex: u32 = 4');
  await execute.click();
  await checkPixels(canvas, triangle, ['c1f6c6ff', clear]);
  await changeSource(page, 'flat_color = true', 'flat_color = false');
  await execute.click();
  await checkPixels(canvas, [[0.25,0.25],[0.1,0.4],[0.75,0.75]], ['e15428ff', '1464b4ff', clear]);
  await changeSource(page, 'draw_triangle = true', 'draw_triangle = false');
  await execute.click();
  await checkPixels(canvas, triangle, [clear, clear]);
  await changeSource(page, 'test_missing_indirect = false', 'test_missing_indirect = true');
  await execute.click();
  await expect(page.locator('#project-output')).toContainText(/indirect.*usage|usage.*indirect/i, {timeout:45000});

  await select(page, 'shader_vertex_color');
  await execute.click();
  const vertices = [[0.20,0.25],[0.80,0.75],[0.5,0.5]];
  const red = 'c50b39ff', blue = '119bf5ff';
  await checkPixels(canvas, vertices, [red, blue, clear]);
  await changeSource(page, 'swap_colors = false', 'swap_colors = true');
  await execute.click();
  await checkPixels(canvas, vertices, [blue, red, clear]);
  await canvas.screenshot({path:info.outputPath('bound-colors-swapped.png')});
  await page.locator('#file-tree button[data-path="draw.wgsl"]').click();
  await changeSource(page, 'unpack4x8unorm(0xff000000u | (word * 2365747u + 5942056u))',
    'vec4<f32>(1.0, 0.0, 1.0, 1.0)');
  await execute.click();
  await checkPixels(canvas, vertices, ['ff00ffff', 'ff00ffff', clear]);
});

// Playwright encloses fractional CSS bounds. Chromium snaps the presented
// surface to the nearest CSS pixel in a scale:'css' screenshot.
async function captureFrame(canvas, path) {
  await canvas.scrollIntoViewIfNeeded();
  const box = await canvas.boundingBox();
  const shot = png.PNG.sync.read(await canvas.screenshot({scale:'css', path}));
  const frame = new png.PNG({width:Math.round(box.width), height:Math.round(box.height)});
  const x = Math.round(box.x) - Math.floor(box.x), y = Math.round(box.y) - Math.floor(box.y);
  png.PNG.bitblt(shot, frame, x, y, frame.width, frame.height, 0, 0);
  return frame;
}

test('perspective edit reproduces the reference frames on the editor canvas', async ({page}, info) => {
  test.setTimeout(120000);
  const inputs = await loadPerspectiveReference();
  const requests = [];
  const otherPages = [];
  page.context().on('page', other => otherPages.push(other));
  page.context().on('request', request => requests.push({path:new URL(request.url()).pathname, type:request.resourceType()}));
  const demoRoute = /\/shader_(?:perspective|vertex_color)(?:\/|$)/;
  await page.context().route(demoRoute, route => route.abort('blockedbyclient'));
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#auto-execute').uncheck();
  await select(page, 'shader_perspective');
  const canvas = page.locator('#graphics-canvas');
  const controls = [[13,6],[17,7],[10,11],[13,13]];
  const originalRed = 'vertex_one_red: f32 = 0.5', editedRed = 'vertex_one_red: f32 = 0.75';
  async function draw(name, edited) {
    const start = performance.now();
    await page.locator('#execute').click();
    await checkPresentedDevice(canvas);
    await expect(page.locator('#project-output')).toHaveText('3 vertices · 64 × 32', {timeout:45000});
    await expect(page.locator('#execution-status')).toHaveText('Finished');
    info.annotations.push({type:name + '-execute-ms', description:String(performance.now() - start)});
    const expected = Buffer.from(await canvas.evaluate(renderPerspectiveReference, {inputs, edited}));
    await info.attach(name + '-reference.rgba', {body:expected, contentType:'application/octet-stream'});
    const shot = await captureFrame(canvas, info.outputPath(name + '.png'));
    await info.attach(name + '-editor.rgba', {body:shot.data, contentType:'application/octet-stream'});
    expect([shot.width, shot.height]).toEqual([64,32]);
    expect(controls.map(([x,y]) => shot.data[4*(y * shot.width + x)]))
      .toEqual(edited ? [39,81,38,68] : [29,60,34,58]);
    expect(Buffer.compare(shot.data, expected), name + ' editor frame vs reference').toBe(0);
    await canvas.screenshot({scale:'device', path:info.outputPath(name + '-device.png')});
  }
  await draw('original', false);
  await changeSource(page, originalRed, editedRed);
  await draw('edited', true);
  await page.locator('#editor .cm-content').focus();
  await page.keyboard.press('ControlOrMeta+z');
  expect(await outputText(page, 'editor')).toContain(originalRed);
  await revealDiagnostics(page);
  await draw('restored', false);

  await page.locator('#file-tree button[data-path="fragment.wgsl"]').click();
  await changeSource(page, 'return _e3;', 'return @;');
  await page.locator('#execute').click();
  await expect(page.locator('#execution-status')).toHaveText('Failed', {timeout:45000});
  const diagnostic = await page.locator('#project-output').innerText();
  await info.attach('invalid-shader.txt', {body:diagnostic});
  expect(diagnostic).toContain('fragment.wgsl');
  expect(diagnostic).toMatch(/15:12.*expected/i);
  await changeSource(page, 'return @;', 'return _e3;');
  await draw('recovered', false);

  await page.evaluate(observePendingDraw);
  await page.locator('#execute').click();
  await page.waitForFunction(() => window.pendingDraw.held);
  await page.locator('#project-kind').selectOption('example:foreach');
  await expect(page.locator('#filename')).toHaveText('foreach.tower');
  expect(await canvas.evaluate(c => c.getContext('webgpu').getConfiguration())).toBeNull();
  const held = await captureFrame(canvas, info.outputPath('held.png'));
  const boundary = await page.evaluate(() => {
    const gate = window.pendingDraw;
    const boundary = gate.events.length;
    gate.release();
    return boundary;
  });
  await page.waitForFunction(() => window.pendingDraw.events.includes('held device destroyed'));
  await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
  const events = await page.evaluate(() => window.pendingDraw.events);
  await info.attach('ownership.json', {body:JSON.stringify({events, boundary}), contentType:'application/json'});
  expect(events.slice(boundary)).toEqual(['held device destroyed']);
  await expect(page.locator('#project-kind')).toHaveValue('example:foreach');
  const cleared = await captureFrame(canvas, info.outputPath('cleared.png'));
  const pixels = new Set(new Uint32Array(cleared.data.buffer, cleared.data.byteOffset, cleared.data.length/4));
  expect(cleared.data.equals(held.data)).toBe(true);
  expect(pixels.size).toBe(1);
  await info.attach('requests.json', {body:JSON.stringify(requests), contentType:'application/json'});
  expect(requests.filter(r => demoRoute.test(r.path))).toEqual([]);
  // The isolation service worker can reload the root in this same tab.
  expect(new Set(requests.filter(r => r.type === 'document').map(r => r.path))).toEqual(new Set(['/']));
  expect(otherPages).toHaveLength(0);
  expect(await canvas.evaluate(c => c.getContext('webgpu').getConfiguration())).toBeNull();
});
