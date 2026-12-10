import {installArchivedCatalog} from './archived-graphics.mjs';
import {test, expect} from './failure-diagnostics.mjs';
import png from 'pngjs';
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {loadPerspectiveReference} from './perspective-reference.mjs';
import {observeFareReplies} from './pending-fare-reply.mjs';
import {expectRows, openTemporalFixture} from './temporal-rows.mjs';
import {observePendingDraw, observePresentation, traceAdapter} from './pending-graphics-draw.mjs';
import {outputText} from './output-text.mjs';
import {observeFrameReplies, traceFrameResources} from './frame-readback-trace.mjs';
import {exportProject, importProject} from '../../src/project-archive.mjs';
import {shaderSourceDigest, shaderTarget, moduleKey} from '../../src/shader-package.mjs';
import {newProject} from '../../src/projects.mjs';
import {revealDiagnostics, savedProject} from './project-helpers.mjs';

// Every case which draws or observes the physical device holds the same lock across profiles.
const device = {lock:'graphics-adapter'};

// Use native Vulkan for WebGPU and canvas presentation in Headless Shell.
// The offscreen compositor does not need an X display or a window surface.
if (process.platform === 'linux') {
  test.use({launchOptions: async ({launchOptions}, use) => {
    await use({args:['--enable-webgpu-developer-features', '--use-angle=vulkan', '--enable-features=Vulkan', '--disable-vulkan-surface'], ...launchOptions});
  }});
}

test.beforeEach(async ({page}) => {
  await page.addInitScript(observePresentation);
  await page.context().route(/\/(?:execution|graphics)-worker\.js$/, async route => {
    // The local site can reset the connection while serving a worker script.
    const response = await route.fetch({maxRetries:1});
    await route.fulfill({response,body:'(' + traceAdapter.toString() + ')();\n' + await response.text()});
  });
});

async function select(page, id) {
  await page.locator('#project-kind').selectOption('example:' + id);
  await expectGraphicsProject(page, id);
}

async function openGraphics(page, id) {
  const preference = await page.addInitScript(id => {
    localStorage.setItem('tower-project-selected-v1', 'example:' + id);
    localStorage.setItem('tower-auto-execute-v1', 'false');
  }, id);
  await page.goto('/');
  await preference.dispose();
  await expect(page.locator('#auto-execute')).not.toBeChecked();
  await expectGraphicsProject(page, id);
}

async function expectGraphicsProject(page, id) {
  await expect(page.locator('#filename')).toHaveText(id === 'gpu_vertex_color' ? 'playground_vertex_color/webgpu.tower' : 'main.tower');
  await expect.poll(() => outputText(page, 'editor')).toContain(
    {gpu_indirect:'draw_triangle', gpu_vertex_color:'swap_colors', gpu_perspective:'vertex_one_red'}[id]);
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
  const configuredAdapter = window.presentedAdapter;
  return {status:document.querySelector('#execution-status')?.innerText, configuredAdapter,
    output:document.querySelector('#project-output')?.innerText};
}

// The stock reporter prints an inline text attachment on failure, even when
// CI skips archiving. Read the current canvas; an earlier draw may have retired.
test.afterEach(async ({page}, info) => {
  if (info.status !== info.expectedStatus && !page.isClosed()) {
    const state = await page.evaluate(editorGraphicsState);
    await info.attach('editor graphics', {body:JSON.stringify(state)});
    const transition = await page.evaluate(() => window.frameRequests && ({
      requests:window.frameRequests, replies:window.frameReplies, events:window.pendingDraw?.events,
    }));
    if (transition) await info.attach('failed-transition.json', {body:JSON.stringify(transition), contentType:'application/json'});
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

async function checkPixels(canvas, points, colors, path) {
  await checkPresentedDevice(canvas);
  let pixels;
  await expect.poll(async () => {
    const {width, height, data} = png.PNG.sync.read(await canvas.screenshot({scale:'css', path}));
    pixels = data;
    return points.map(([x,y]) => {
      const offset = 4 * (Math.floor(y * height) * width + Math.floor(x * width));
      return data.subarray(offset, offset + 4).toString('hex');
    });
  }, {timeout:45000}).toEqual(colors);
  return pixels;
}

test('the stock bound-color draw keeps its selected result panes through refusal and cancel', {...device, tag:'@mobile-only'}, async ({page}, info) => {
  test.setTimeout(120000);
  await openGraphics(page, 'gpu_vertex_color');
  await page.locator('#build-targets summary').click();
  await page.locator('#target-linux').check();
  for (const key of ['interpreter','fast','wasm','linux']) await expect(page.locator('#target-'+key)).toBeChecked();
  await page.locator('#build-targets summary').click();
  const execute = page.locator('#execute'), canvas = page.locator('#graphics-canvas');
  const panes = ['interpreter-column','fast-column','wasm-column'];
  async function instructions() {
    for (const id of ['core-instructions','fast-disassembly','llvm-before','llvm-after','wasm-disassembly','linux-disassembly']) {
      await expect(page.locator('#'+id)).toBeVisible();
      expect(await outputText(page,id),id).toMatch(/\S/);
    }
  }
  await execute.click();
  await checkPixels(canvas, [[.2,.25],[.8,.75],[.5,.5]], ['c50b39ff','119bf5ff','112233ff']);
  await instructions();
  for (const id of panes) {
    const summary = page.locator('#'+id+' .graphics-status');
    await expect(summary).toBeVisible();
    await expect(summary).toHaveText('6 vertices · 64 × 32');
  }
  // The Linux object can reference either missing provider import first.
  await expect(page.locator('#linux-error')).toHaveText(
    /^Link failed: undefined ELF symbol: (?:gpu_begin_frame|tower_shader_bound_vertex)$/);
  await expect(page.locator('#linux-phase')).toHaveText('Object emitted · link failed');
  await expect(page.locator('#linux-downloads')).toBeHidden();
  await expect(page.locator('#linux-column')).toHaveAttribute('aria-busy','false');
  await page.screenshot({path:info.outputPath('bound-results.png')});

  await page.evaluate(() => { window.testAdapter = 'refused'; });
  await execute.click();
  // The refusal and the Linux target both finish before the panes settle.
  await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','false', {timeout:45000});
  await expect(page.locator('#project-output')).toHaveText('WebGPU adapter unavailable');
  await instructions();
  for (const id of panes) {
    const error = page.locator('#'+id+' .runner-error[role="alert"]');
    await expect(error).toBeVisible();
    await expect(error).toContainText('WebGPU adapter unavailable');
  }
  await page.evaluate(() => { window.testAdapter = undefined; });
  await observePendingDraw(page);
  await execute.click();
  await page.waitForFunction(() => window.pendingDraw.held);
  await expect(page.locator('#interpreter-column .graphics-status')).toHaveText('Drawing…');
  for (const id of panes) await expect(page.locator('#'+id+' [role="alert"]')).toBeHidden();
  await page.locator('#cancel-execution').click();
  await expect(page.locator('#interpreter-column .graphics-status')).toHaveText('Cancelled');
  for (const id of panes) await expect(page.locator('#'+id+' [role="alert"]')).toBeHidden();
  await instructions();
  await page.evaluate(() => window.pendingDraw.release());
  await page.waitForFunction(() => window.pendingDraw.events.includes('held device destroyed'));
  await expect(page.locator('#execution-status')).toHaveText('Cancelled');
  await page.locator('#project-kind').selectOption('example:base64');
  await expect(page.locator('.graphics-status')).toHaveCount(0);
  await execute.click();
  await expect(page.locator('#execution-status')).toContainText('Finished · backends match', {timeout:45000});
  for (const id of ['execution-output','fast-output','llvm-output']) {
    await expect(page.locator('#'+id)).toHaveText('Y2F0ZG9neA==');
    await expect(page.locator('#'+id+' mark')).toHaveText(id === 'execution-output' ? ['Y2F0','ZG9n','eA=='] : []);
  }
});

// These cases deliberately withhold the adapter and never submit GPU work.
test.describe(() => {
  test.describe.configure({mode:'parallel'});
  test('graphics projects diagnose an unavailable WebGPU adapter in the playground', {tag:'@desktop-only'}, async ({page}) => {
    test.setTimeout(120000);
    await page.goto('/');
    await expect(page.locator('#status')).toContainText('Complete');
    await page.locator('#auto-execute').uncheck();
    for (const id of ['gpu_indirect', 'gpu_vertex_color', 'gpu_perspective']) {
      await page.evaluate(() => { window.testAdapter = 'missing'; });
      await select(page, id);
      await page.locator('#execute').click();
      await expect(page.locator('#project-output')).toHaveText('WebGPU adapter unavailable', {timeout:45000});
      await expect(page.locator('#execution-status')).toHaveText(/^Failed(?: · target build failed)?$/, {timeout:45000});
      expect(await page.evaluate(() => window.observedSubmits)).toBe(0);
      await expect(page.locator('#project-kind')).toBeEnabled();
      await expect(page).toHaveURL(new URL('/', page.url()).href);
    }
  });

  test('perspective project reports adapter refusal after compilation', {tag:'@mobile-only'}, async ({page}) => {
    await page.addInitScript(() => { window.testAdapter = 'refused'; });
    await openGraphics(page, 'gpu_perspective');
    await page.locator('#execute').click();
    await expect(page.locator('#project-output')).toHaveText('WebGPU adapter unavailable');
    await expect(page.locator('#execution-status')).toHaveText(/^Failed(?: · target build failed)?$/);
    expect(await page.evaluate(() => window.observedSubmits)).toBe(0);
  });
});

test('edited Tower draws appear on the shared canvas', device, async ({page}, info) => {
  test.setTimeout(240000);
  await openGraphics(page, 'gpu_indirect');
  const canvas = page.locator('#graphics-canvas');
  const execute = page.locator('#execute');
  const clear = '112233ff';
  async function draw(vertices, points, colors) {
    await execute.click();
    // The canvas can present before the other backends finish this edit.
    await page.waitForFunction(() => document.querySelector('#execution-panel').getAttribute('aria-busy') === 'false',
      undefined, {timeout:45000});
    await expect(page.locator('#project-output')).toHaveText(vertices + ' vertices · 720 × 450');
    await checkPixels(canvas, points, colors);
  }
  const triangle = [[0.25,0.25],[0.75,0.75]];
  await draw(3, triangle, ['f59136ff', clear]);
  if (info.project.name === 'mobile') await test.step('reopen the saved count edit', async () => {
    await page.locator('#file-tree button[data-path="count.tower"]').click();
    await changeSource(page, 'enabled * 3', 'enabled * 0');
    await draw(0, triangle, [clear, clear]);
    await page.reload();
    await expect(page.locator('#filename')).toHaveText('count.tower');
    await expect.poll(() => outputText(page, 'editor')).toContain('enabled * 0');
    await draw(0, triangle, [clear, clear]);
    await changeSource(page, 'enabled * 0', 'enabled * 3');
    await page.locator('#file-tree button[data-path="main.tower"]').click();
  });
  await changeSource(page, 'first_vertex: u32 = 0', 'first_vertex: u32 = 4');
  await draw(3, triangle, ['c1f6c6ff', clear]);
  await changeSource(page, 'flat_color = true', 'flat_color = false');
  await draw(3, [triangle[0],[0.1,0.4],triangle[1]], ['e15428ff', '1464b4ff', clear]);
  if (info.project.name === 'desktop') {
    await test.step('clear the draw and reject the missing indirect usage', async () => {
      await changeSource(page, 'draw_triangle = true', 'draw_triangle = false');
      await draw(0, triangle, [clear, clear]);
      await changeSource(page, 'test_missing_indirect = false', 'test_missing_indirect = true');
      await execute.click();
      await expect(page.locator('#project-output')).toContainText(/indirect.*usage|usage.*indirect/i, {timeout:45000});
    });
  }
  await test.step('a borrowed WebIDL render pass clips the shared Tower draw', async () => {
    const source = await readFile(new URL('../../../scaffolding/examples/playground_webgpu/scissor.tower', import.meta.url), 'utf8');
    await changeSource(page, await outputText(page, 'editor'), source);
    await execute.click();
    const points = [[0.125,0.25],[0.375,0.25]];
    await checkPixels(canvas, points, ['f59136ff', clear]);
    await changeSource(page, '0, 0, 16, 32', '0, 0, 32, 32');
    await execute.click();
    await checkPixels(canvas, points, ['f59136ff','f59136ff']);
  });
  if (info.project.name === 'desktop') await test.step('resolve GPU pass timestamps on the presented frame', async () => {
    const fixture = new URL('../../../scaffolding/tests/gpu_timestamps/timed_indirect.tower', import.meta.url);
    const adapter = await page.evaluate(() => window.presentedAdapter);
    const source = await readFile(fixture, 'utf8') + '\nrecord_timed_indirect();\n';
    await changeSource(page, await outputText(page, 'editor'), source);
    await execute.click();
    if (!adapter.timestamps) {
      await expect(page.locator('#project-output')).toContainText('WebGPU device lacks timestamp-query', {timeout:45000});
      return;
    }
    const report = page.locator('#project-output');
    const summary = /^3 vertices · 720 × 450 · 4 timestamps (\d+) (\d+) (\d+) (\d+) ns$/;
    await expect(report).toHaveText(summary, {timeout:45000});
    await checkPixels(canvas, triangle, ['f59136ff', clear]);
    const presented = await page.evaluate(() => window.presentedAdapter);
    expect(presented).toMatchObject({isFallbackAdapter:false, timestamps:true});
    const ticks = (await report.innerText()).match(summary).slice(1);
    for (let i = 1; i < ticks.length; ++i) {
      expect(BigInt(ticks[i])).toBeGreaterThanOrEqual(BigInt(ticks[i - 1]));
    }
    expect(BigInt(ticks[3])).toBeGreaterThan(0n);
    await info.attach('timed-frame.json', {contentType:'application/json',
      body:JSON.stringify({adapter:presented, pixels:['f59136ff',clear], ticks})});
  });
});

// SHA-256 of the CPU fixture's complete swapped 64 × 32 RGBA8 frame.
const swappedBoundDigest = '7f2612ae3fee4edad654a581446daece2988e6a118bf4ee0f1e84016bbf05233';

test('bound vertex colors executes imported stages on the editor canvas', device, async ({page}, info) => {
  test.setTimeout(180000);
  await page.addInitScript(() => {
    localStorage.setItem('tower-project-selected-v1', 'example:gpu_vertex_color');
    localStorage.setItem('tower-auto-execute-v1', 'false');
  });
  await page.goto('/');
  await expect(page.locator('#filename')).toHaveText('playground_vertex_color/webgpu.tower');
  await page.evaluate(() => { window.traceShaderImports = window.captureImportPixels = true; });
  const canvas = page.locator('#graphics-canvas');
  const execute = page.locator('#execute');
  // shader_vertex_color/webgpu/fixture.tower produces stock and swapped. For
  // the fragment edit replace each covered CPU pixel with opaque magenta.
  const frames = {
    stock: 'dbd33a51a2f6a24bea0dbbf5c6c1192dd4cb03f94a1a751d38bb8b8aa359272c',
    swapped: swappedBoundDigest,
    magenta: '20ba6435cb948ac2251367e8a69a4158e3f7987aad5908c94dc034a9e3c53ad6',
    clear: 'ac79b5393b5ef7a9ba5f84a08e7c63e0faf228bfcc092f6d927fcf4fe50ae1d4',
  };
  const file = path => page.locator('#file-tree button[data-path="' + path + '"]');
  const previous = new Map();
  async function draw(label, reference, changedStage) {
    await page.evaluate(() => { window.importTraces = {}; window.importPixels = {}; });
    await execute.click();
    await expect(page.locator('#execution-status')).toContainText('Finished · backends match', {timeout:45000});
    await checkPresentedDevice(canvas);
    let frame;
    await expect.poll(async () => {
      frame = await captureFrame(canvas, info.outputPath(label + '.png'));
      return createHash('sha256').update(frame.data).digest('hex');
    }, {timeout:45000}).toBe(reference);
    expect([frame.width,frame.height]).toEqual([64,32]);
    await info.attach(label + '.rgba', {body:frame.data, contentType:'application/octet-stream'});
    const traces = await page.evaluate(() => window.importTraces);
    await info.attach(label + '-device.json', {body:JSON.stringify(traces), contentType:'application/json'});
    expect(Object.keys(traces).sort()).toEqual(['fast','interpreter','llvm']);
    const pixels = await page.evaluate(() => window.importPixels);
    for (const [backend,trace] of Object.entries(traces)) {
      const bytes = Buffer.from(pixels[backend]);
      expect(bytes.equals(frame.data), backend + ' bitmap vs presented frame').toBe(true);
      await info.attach(label + '-' + backend + '.rgba', {body:bytes, contentType:'application/octet-stream'});
      expect(trace.adapter.isFallbackAdapter).toBe(false);
      expect(trace.selectors).toEqual([]);
      expect(trace.pipeline.map(s => s.entry)).toEqual(['vs','fs']);
      const codes = trace.pipeline.map(s => s.wgsl);
      if (previous.has(backend)) {
        const before = previous.get(backend);
        expect(codes.map((code,i) => code !== before[i])).toEqual([changedStage === 'vertex', changedStage === 'fragment']);
      }
      previous.set(backend,codes);
      expect(trace.submits).toBe(1);
      expect(trace.completed).toBeGreaterThan(0);
    }
  }
  await draw('stock', frames.stock);
  for (const id of ['core-instructions','fast-disassembly','llvm-before','llvm-after','wasm-disassembly']) {
    await expect(page.locator('#'+id)).toBeVisible();
    await expect.poll(() => outputText(page,id)).toMatch(/\S/);
  }
  for (const target of ['linux','linux-arm','windows','windows-arm','mac','mac-arm']) {
    const option = page.locator('#target-'+target);
    if (await option.count() && await option.isChecked())
      await expect.poll(() => outputText(page,target+'-disassembly')).toMatch(/\S/);
  }
  for (const id of ['interpreter-column','fast-column','wasm-column'])
    await expect(page.locator('#'+id)).toBeVisible();
  await changeSource(page, 'swap_colors = false', 'swap_colors = true');
  await draw('swapped', frames.swapped);
  // Both profiles exercise a live source edit and all three presented frames.
  // The desktop session continues through stage replacement, repair and ZIP Open.
  if (info.project.name === 'mobile') return;
  await changeSource(page, 'swap_colors = true', 'swap_colors = false');
  const fragment = 'playground_vertex_color/my_fragment_shader.tower', vertex = 'playground_vertex_color/my_vertex_shader.tower';
  const expression = '*flat * 2365747 + 5942056';
  await file(fragment).click();
  await changeSource(page, expression, '16711935');
  await draw('fragment', frames.magenta, 'fragment');
  const download = page.waitForEvent('download');
  await page.locator('#save').click();
  const zip = info.outputPath('magenta.zip');
  await (await download).saveAs(zip);
  const packed = await importProject(new Blob([await readFile(zip)]));
  expect(packed.files.every(f => f.path.endsWith('.tower'))).toBe(true);
  expect(packed.files.find(f => f.path === fragment).text).toContain('return 16711935;');
  await changeSource(page, 'return 16711935;', 'return flat;');
  await execute.click();
  await expect(page.locator('#project-output')).toContainText('Expected u32', {timeout:45000});
  await expect(page.getByRole('button', {name:/Go to error at .*my_fragment_shader.tower/})).toBeVisible();
  expect(await page.evaluate(() => window.observedSubmits)).toBe(0);
  expect(createHash('sha256').update((await captureFrame(canvas)).data).digest('hex')).toBe(frames.magenta);
  await changeSource(page, 'return flat;', 'return ' + expression + ';');
  await draw('repaired', frames.stock, 'fragment');
  await file(vertex).click();
  await changeSource(page, 'position.x = x;', 'position.x = 0;');
  await draw('collapsed', frames.clear, 'vertex');
  await changeSource(page, 'position.x = 0;', 'position.x = x;');
  await draw('restored', frames.stock, 'vertex');
  await file(fragment).click();
  await changeSource(page, 'gpu_fragment(pixel)', 'gpu_vertex(pixel)');
  await execute.click();
  await expect(page.locator('#project-output')).toContainText('expected vertex index and position output');
  expect(await page.evaluate(() => window.observedSubmits)).toBe(0);
  expect(createHash('sha256').update((await captureFrame(canvas)).data).digest('hex')).toBe(frames.stock);
  await page.locator('#file').setInputFiles(zip);
  await expect(page.locator('#project-kind')).not.toHaveValue('example:gpu_vertex_color');
  await draw('reopened', frames.magenta, 'fragment');
  // A saved application can select stages without catalog metadata. With
  // every output pane disabled it uses the dedicated graphics worker.
  delete packed.shaderPackage;
  packed.name = 'Imported stages without a catalog';
  await page.locator('#build-targets summary').click();
  for (const id of ['interpreter','fast','wasm']) await page.locator('#target-' + id).uncheck();
  await page.locator('#build-targets summary').click();
  await page.locator('#file').setInputFiles({name:'stages.zip', mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(packed).arrayBuffer())});
  await expect(page.locator('#project-kind option:checked')).toHaveText(packed.name);
  await execute.click();
  await checkPresentedDevice(canvas);
  await expect.poll(async () => createHash('sha256').update((await captureFrame(canvas)).data).digest('hex'),
    {timeout:45000}).toBe(frames.magenta);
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

async function comparePerspectiveFrame(canvas, info, name, referenceFrame, edited) {
  const reference = await referenceFrame(canvas, edited);
  await info.attach(name + '-reference.rgba', {body:reference, contentType:'application/octet-stream'});
  const shot = await captureFrame(canvas, info.outputPath(name + '.png'));
  await info.attach(name + '-editor.rgba', {body:shot.data, contentType:'application/octet-stream'});
  expect([shot.width, shot.height]).toEqual([64,32]);
  expect(Buffer.compare(shot.data, reference), name + ' editor frame vs reference').toBe(0);
  return shot;
}

test('perspective edit reproduces the reference frames on the editor canvas', device, async ({page}, info) => {
  test.setTimeout(120000);
  const referenceFrame = await loadPerspectiveReference();
  const requests = [];
  const otherPages = [];
  page.context().on('page', other => otherPages.push(other));
  page.context().on('request', request => requests.push({path:new URL(request.url()).pathname, type:request.resourceType()}));
  const demoRoute = /\/shader_(?:perspective|vertex_color)(?:\/|$)/;
  await page.context().route(demoRoute, route => route.abort('blockedbyclient'));
  await page.addInitScript(() => {
    localStorage.setItem('tower-project-selected-v1', 'example:gpu_perspective');
    localStorage.setItem('tower-auto-execute-v1', 'false');
  });
  await page.goto('/');
  await expect(page.locator('#project-kind')).toHaveValue('example:gpu_perspective');
  const canvas = page.locator('#graphics-canvas');
  const controls = [[13,6],[17,7],[10,11],[13,13]];
  const originalRed = 'vertex_one_red: f32 = 0.5', editedRed = 'vertex_one_red: f32 = 0.75';
  async function draw(name, edited) {
    const start = performance.now();
    await page.locator('#execute').click();
    await checkPresentedDevice(canvas);
    await expect(page.locator('#project-output')).toHaveText('3 vertices · 64 × 32', {timeout:45000});
    await expect(page.locator('#execution-status')).toContainText('Finished · backends match');
    info.annotations.push({type:name + '-execute-ms', description:String(performance.now() - start)});
    const shot = await comparePerspectiveFrame(canvas, info, name, referenceFrame, edited);
    expect(controls.map(([x,y]) => shot.data[4*(y * shot.width + x)]))
      .toEqual(edited ? [39,81,38,68] : [29,60,34,58]);
    await canvas.screenshot({scale:'device', path:info.outputPath(name + '-device.png')});
    return shot;
  }
  await page.evaluate(() => { window.traceShaderImports = window.captureImportPixels = true; });
  await draw('original', false);
  await expect(page.locator('#wasm-build')).toContainText('Invoked LLVM');
  // The unchanged LLVM executable is cached independently of the canvas format.
  if (info.project.name === 'desktop') {
    await draw('repeat', false);
    await expect(page.locator('#wasm-build')).toContainText('Reused executable');
  }
  await changeSource(page, originalRed, editedRed);
  await draw('edited', true);
  await expect(page.locator('#wasm-build')).toContainText('Invoked LLVM');
  await page.locator('#editor .cm-content').focus();
  await page.keyboard.press('ControlOrMeta+z');
  expect(await outputText(page, 'editor')).toContain(originalRed);
  await revealDiagnostics(page);
  const restored = await draw('restored', false);

  const referenceDir = new URL('../fixtures/perspective/', import.meta.url);
  const stock = await readFile(new URL('perspective.rgba', referenceDir));
  const scaled = await readFile(new URL('three_quarter.rgba', referenceDir));
  const hash = data => createHash('sha256').update(data).digest('hex');
  async function checkImportFrame(label, reference, stages, shot) {
    const frame = shot ?? await captureFrame(canvas, info.outputPath(label + '.png'));
    expect(frame.data.equals(reference), label + ' vs CPU').toBe(true);
    await info.attach(label + '.rgba', {body:frame.data, contentType:'application/octet-stream'});
    const traces = await page.evaluate(() => window.importTraces);
    await info.attach(label + '-device.json', {body:JSON.stringify(traces), contentType:'application/json'});
    expect(Object.keys(traces).sort()).toEqual(['fast','interpreter','llvm']);
    const pixels = await page.evaluate(() => window.importPixels);
    for (const [backend,trace] of Object.entries(traces)) {
      const bytes = Buffer.from(pixels[backend]);
      expect(bytes.equals(reference), backend + ' ' + label + ' vs CPU').toBe(true);
      await info.attach(label + '-' + backend + '.rgba', {body:bytes, contentType:'application/octet-stream'});
      expect(trace.selectors).toEqual(stages);
      expect(trace.adapter.isFallbackAdapter).toBe(false);
      expect(trace.submits).toBe(1);
      expect(trace.pipeline).toEqual(traces.interpreter.pipeline);
      expect(trace.completed).toBeGreaterThan(0);
      expect(trace.pipeline.map(s => s.entry)).toEqual(['main','main']);
    }
    return traces.interpreter.pipeline.map(s => hash(s.wgsl));
  }
  async function executeImport(label, reference, stages) {
    await page.evaluate(() => { window.importTraces = {}; window.importPixels = {}; });
    await page.locator('#execute').click();
    await checkPresentedDevice(canvas);
    await expect(page.locator('#execution-status')).toContainText('Finished · backends match');
    return checkImportFrame(label, reference, stages);
  }
  const originalHashes = await checkImportFrame('stock-imports', stock, [], restored);
  // Mobile has checked its device-scale frames, source edit, undo and every backend's bitmap.
  // The desktop continues through shader-package edits, archive contents and worker retirement.
  if (info.project.use.isMobile) return;
  const beforeEdit = await savedProject(page);
  const file = 'smooth_fragment.tower';
  await page.locator('#file-tree button[data-path="' + file + '"]').click();
  await changeSource(page, 'return *input;', 'return *input * 0.75;');
  const editedHashes = await executeImport('fragment-edit', scaled, ['color']);
  expect(editedHashes[0]).toBe(originalHashes[0]);
  expect(editedHashes[1]).not.toBe(originalHashes[1]);
  const download = page.waitForEvent('download');
  await page.locator('#save').click();
  const zip = info.outputPath('scaled.zip');
  await (await download).saveAs(zip);
  const packed = await importProject(new Blob([await readFile(zip)]));
  expect(packed.files.map(f => f.path)).toEqual(['main.tower','perspective_vertex.tower','perspective_fragment.tower',
    'smooth_vertex.tower','smooth_fragment.tower']);
  expect(packed.files).toEqual(beforeEdit.files.map(f => f.path === file
    ? {...f, text:f.text.replace('return *input;', 'return *input * 0.75;')} : f));
  expect(packed.shaderPackage.target).toEqual(shaderTarget);
  for (const asset of packed.shaderPackage.modules) {
    expect(asset.compilerSha256).toBe(packed.shaderPackage.compilerSha256);
    expect(asset.sourceSha256).toBe(await shaderSourceDigest(packed, asset.reads));
    expect(asset.key).toBe(await moduleKey(asset.compilerSha256, asset.sourceSha256, asset.path, asset.stages));
  }
  expect(packed.shaderPackage.modules.map(s => [s.sha256,hash(s.wgsl)]))
    .toEqual(editedHashes.map(h => [h,h]));

  await changeSource(page, 'return *input * 0.75;', 'return input;');
  await page.locator('#execute').click();
  await expect(page.locator('#execution-status')).toHaveText(/^Failed(?: · backends match)?(?: · target build failed)?$/, {timeout:45000});
  const diagnostic = await page.locator('#project-output').innerText();
  await info.attach('invalid-shader.txt', {body:diagnostic});
  expect(diagnostic).toContain('Expected f32');
  await expect(page.getByRole('button', {name:'Go to error at smooth_fragment.tower:5:12'})).toBeVisible();
  const heldEdit = await captureFrame(canvas, info.outputPath('invalid-edit.png'));
  expect(heldEdit.data.equals(scaled)).toBe(true);
  expect(await page.evaluate(() => window.observedSubmits)).toBe(0);
  await changeSource(page, 'return input;', 'return *input;');
  expect(await executeImport('recovered', stock, ['color'])).toEqual(originalHashes);
  await page.locator('#file').setInputFiles(zip);
  await expect(page.locator('#project-kind')).not.toHaveValue('example:gpu_perspective');
  await expect.poll(() => outputText(page, 'editor')).toContain('return *input * 0.75;');
  expect(await executeImport('reopened', scaled, ['color'])).toEqual(editedHashes);

  await observePendingDraw(page);
  await page.locator('#execute').click();
  await page.waitForFunction(() => window.pendingDraw.held);
  await page.locator('#project-kind').selectOption('example:foreach');
  await expect(page.locator('#filename')).toHaveText('foreach.tower');
  expect(await page.evaluate(() => window.presentedAdapter)).toBeNull();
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
  expect(await page.evaluate(() => window.presentedAdapter)).toBeNull();
});

test('switching directly between fare and perspective drains the previous project', {...device, tag:'@mobile-only'}, async ({page}, info) => {
  test.setTimeout(180000);
  const referenceFrame = await loadPerspectiveReference();
  const picker = page.locator('#project-kind'), canvas = page.locator('#graphics-canvas');
  const input = page.getByLabel('Input', {exact:true}), output = page.locator('#project-output');
  const execute = page.locator('#execute');
  const observations = [];
  const workers = [];
  page.on('worker', worker => {
    const path = new URL(worker.url()).pathname;
    if (!['/execution-worker.js', '/temporal-project-worker.js'].includes(path)) return;
    const id = workers.length;
    workers.push({id, path, opened:performance.now()});
    worker.on('close', () => { workers[id].closed = performance.now(); });
  });
  async function observe(step) {
    const ms = performance.now();
    const state = await page.evaluate(() => ({
      project:document.querySelector('#project-kind').value, stdin:document.querySelector('#program-input').value,
      output:document.querySelector('#project-output').innerText, status:document.querySelector('#execution-status').innerText,
    }));
    observations.push({step, ms, ...state});
  }
  async function fare(step, mode, values, entries) {
    await page.waitForFunction(mode => document.querySelector('#project-output strong')?.textContent.startsWith(mode), mode,
      {timeout:60000});
    await expectRows(page, mode, ['Cars needed','Price per car','Total fare'].map((label,i) =>
      [label, values[i], entries[i]]));
    await observe(step);
  }
  async function frame(name, edited) {
    // Selection clears this panel before auto-execution starts. An idle
    // execution panel in that interval does not establish presentation.
    await page.waitForFunction(() => document.querySelector('#project-output').textContent.trim() &&
      document.querySelector('#execution-panel').getAttribute('aria-busy') === 'false', undefined, {timeout:45000});
    await checkPresentedDevice(canvas);
    await expect(output).toHaveText('3 vertices · 64 × 32');
    await expect(page.locator('#execution-status')).toContainText('Finished · backends match');
    await comparePerspectiveFrame(canvas, info, name, referenceFrame, edited);
    await observe(name);
  }

  await page.addInitScript(() => localStorage.setItem('tower-auto-execute-v1', 'false'));
  await page.goto('/');
  const fareId = await openTemporalFixture(page, 'temporal_receipt', ['fare_project.tower','meter.tower'], '63');
  await page.evaluate(observeFareReplies);
  const readTrace = () => page.evaluate(() => ({fare:window.fareReplies.events, gpu:window.pendingDraw?.events}));
  let trace;
  try {
    await select(page, 'gpu_perspective');
    await execute.click();
    await frame('before-switch', false);
    await observePendingDraw(page);
    await execute.click();
    await page.waitForFunction(() => window.pendingDraw.held);
    await picker.selectOption(fareId);
    await expect(input).toHaveValue('63');
    await page.locator('#auto-execute').check();
    await fare('opened', 'Initial', [2,3,6], [1,1,1]);
    await input.fill('73');
    await fare('edited while draw held', 'Retained', [2,3,6], [1,0,0]);
    expect(await page.evaluate(() => window.presentedAdapter)).toBeNull();
    const clear = await captureFrame(canvas, info.outputPath('held.png'));
    const boundary = await page.evaluate(() => {
      const boundary = window.pendingDraw.events.length;
      window.pendingDraw.release();
      return boundary;
    });
    await page.waitForFunction(() => window.pendingDraw.events.includes('held device destroyed'));
    await expect(picker).toHaveValue(fareId);
    await fare('after draw drain', 'Retained', [2,3,6], [1,0,0]);
    expect(await page.evaluate(() => window.presentedAdapter)).toBeNull();
    const drained = await captureFrame(canvas, info.outputPath('drained.png'));
    expect(clear.data.equals(drained.data)).toBe(true);
    expect(new Set(new Uint32Array(drained.data.buffer, drained.data.byteOffset, drained.data.length / 4)).size).toBe(1);
    expect(await page.evaluate(i => window.pendingDraw.events.slice(i), boundary)).toEqual(['held device destroyed']);

    await input.fill('74');
    await fare('second byte edit', 'Retained', [2,4,8], [0,1,1]);
    await input.fill('x4');
    await expect(output).toContainText('Enter two digits');
    await observe('refused');
    await input.fill('74');
    await fare('recovered accepted trip', 'Retained', [2,4,8], [0,0,0]);
    // Deliver one obsolete receipt over each qualified presentation.
    for (const edited of [false, true]) {
      const trip = edited ? '74' : '48';
      const values = edited ? [2,4,8] : [1,8,8];
      // Keep the completed fare owner while changing to manual execution.
      // The picker must retire its next held apply, before any edited draw.
      if (edited) await page.locator('#auto-execute').uncheck();
      await page.evaluate(() => { window.fareReplies.armed = true; });
      await input.fill(trip);
      if (edited) await execute.click();
      await page.waitForFunction(() => window.fareReplies.held);
      const held = await page.evaluate(() => window.fareReplies.held);
      expect(held.result.retained).toBe(true);
      expect(held.result.rows.map(({entries, value}) => [entries, value])).toEqual(values.map(value => [1, value]));
      expect(held.result.output).toBe('Cars needed = ' + values[0] + '\nPrice per car = ' + values[1] + '\nTotal fare = ' + values[2] + '\n');
      await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy', 'true');
      await observe('holding ' + trip);
      await select(page, 'gpu_perspective');
      const name = edited ? 'edited' : 'original';
      if (edited) {
        await changeSource(page, 'vertex_one_red: f32 = 0.5', 'vertex_one_red: f32 = 0.75');
        await execute.click();
      }
      await frame(name + '-before-reply', edited);
      expect(await page.evaluate(id => window.fareReplies.events.some(e => e.kind === 'terminate' && e.owner === id), held.owner)).toBe(true);
      const sameDevice = await canvas.evaluate(async c => {
        const adapter = window.presentedAdapter;
        const boundary = window.pendingDraw.events.length;
        window.fareReplies.release();
        await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
        return window.presentedAdapter === adapter && boundary === window.pendingDraw.events.length;
      });
      expect(sameDevice).toBe(true);
      await expect(picker).toHaveValue('example:gpu_perspective');
      await frame(name + '-after-reply', edited);
      await picker.selectOption(fareId);
      await expect(input).toHaveValue(trip);
      if (edited) await page.locator('#auto-execute').check();
      await fare('reopened ' + trip, 'Initial', values, [1,1,1]);
      await page.waitForFunction(() => !document.querySelector('#execute').disabled);
      await execute.click();
      await fare('repeated ' + trip, 'Retained', values, [0,0,0]);
    }
    trace = await readTrace();
    await page.close();
    expect(workers.filter(worker => worker.closed === undefined)).toEqual([]);
  } finally {
    if (!trace && !page.isClosed()) trace = await readTrace();
    await info.attach('project-switch.json', {body:JSON.stringify({...trace, observations, workers}, null, 2),
      contentType:'application/json'});
  }
});

test('reload migrates stock shaders and keeps an edited archive available for export', device, async ({page}, info) => {
  test.setTimeout(90000);
  const receipts = {};
  const prior = new URL('../../../scaffolding/examples/', import.meta.url);
  const oldFiles = new Map(await Promise.all([
    ['gpu_indirect','playground_indirect'], ['gpu_vertex_color','playground_vertex_color'],
  ].map(async ([id, dir]) => ['example:' + id, await Promise.all(['main.tower', 'draw.wgsl'].map(async path =>
    ({path, text:await readFile(new URL(dir + '/' + path, prior), 'utf8')})))])));
  await openGraphics(page, 'gpu_indirect');
  const ordinaryId = 'example:gpu_perspective';
  oldFiles.set(ordinaryId, await Promise.all(['main.tower','vertex.wgsl','fragment.wgsl'].map(async path =>
    ({path, text:await readFile(new URL('shader_vertex_color/webgpu/perspective/' + path, prior), 'utf8')}))));
  const edited = oldFiles.get('example:gpu_indirect')[1].text.replace('count * 3u','count * 0u');
  oldFiles.get('example:gpu_indirect')[1].text = edited;
  // Install the two historical snapshots in the same store read on startup.
  await page.evaluate(({rows,ordinaryId}) => new Promise((resolve,reject) => {
    const open = indexedDB.open('tower-projects',1);
    open.onerror = () => reject(open.error);
    open.onsuccess = () => {
      const db = open.result, tx = db.transaction('projects','readwrite'), store = tx.objectStore('projects');
      for (const [id, files] of rows) {
        const get = store.get(id);
        get.onsuccess = () => store.put({...get.result, files, active:files.at(-1).path,
          runtime:id === ordinaryId ? 'program' : 'graphics'});
      }
      tx.oncomplete = () => { db.close(); resolve(); };
      tx.onabort = () => { db.close(); reject(tx.error); };
    };
  }), {rows:[...oldFiles],ordinaryId});
  await page.reload();
  await expect(page.locator('#filename')).toHaveText('draw.wgsl');
  await expect.poll(() => outputText(page, 'editor')).toBe(edited);
  await page.locator('#execute').click();
  const canvas = page.locator('#graphics-canvas');
  const message = 'draw.wgsl: archived WGSL cannot run';
  await expect(page.locator('#project-output')).toContainText(message);
  await expect(page.locator('#project-output')).toContainText('draw.shader.json');
  await expect.poll(() => page.evaluate(() => window.shaderCalls)).toMatchObject({
    interpreter:[0,0], fast:[0,0], llvm:[0,0],
  });
  receipts.storedCustom = {diagnostic:await page.locator('#project-output').innerText(), calls:await page.evaluate(() => window.shaderCalls)};
  const download = page.waitForEvent('download');
  await page.locator('#save').click();
  const archive = await importProject(new Blob([await readFile(await (await download).path())]));
  expect(archive.files).toEqual(oldFiles.get('example:gpu_indirect'));
  archive.name = 'Archived GPU edit';
  await page.locator('#file').setInputFiles({name:'custom.zip', mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(archive).arrayBuffer())});
  await expect(page.locator('#project-kind option:checked')).toHaveText(archive.name);
  await expect.poll(() => outputText(page, 'editor')).toBe(edited);
  await page.locator('#build-targets summary').click();
  for (const id of ['interpreter','fast','wasm']) await page.locator('#target-' + id).uncheck();
  await page.locator('#build-targets summary').click();
  await page.evaluate(() => { window.shaderCalls = {}; });
  await page.locator('#execute').click();
  await expect(page.locator('#project-output')).toContainText(message);
  await expect.poll(() => page.evaluate(() => window.shaderCalls)).toEqual({graphics:[0,0]});
  receipts.openedCustom = {diagnostic:await page.locator('#project-output').innerText(), calls:await page.evaluate(() => window.shaderCalls)};
  await page.locator('#project-kind').selectOption('example:gpu_vertex_color');
  await expect(page.locator('#filename')).toHaveText('draw.shader.json');
  await expect(page.locator('#file-tree button[data-path="draw.shader.json"]')).toBeVisible();
  await expect(page.locator('#file-tree button[data-path="draw.wgsl"]')).toHaveCount(0);
  await page.locator('#execute').click();
  await checkPixels(canvas, [[0.20,0.25],[0.80,0.75]], ['c50b39ff','119bf5ff']);
  receipts.migratedVertexColor = await page.evaluate(() => window.shaderCalls.graphics);
  expect(receipts.migratedVertexColor).toEqual([1,1]);
  await page.locator('#build-targets summary').click();
  for (const id of ['interpreter','fast','wasm']) await page.locator('#target-' + id).check();
  await page.locator('#build-targets summary').click();
  await page.locator('#project-kind').selectOption(ordinaryId);
  await expect(page.locator('#file-tree button[data-path="fragment.shader.json"]')).toBeVisible();
  await expect(page.locator('#filename')).toHaveText('fragment.shader.json');
  const ordinary = await savedProject(page);
  expect(ordinary.runtime).toBe('program');
  expect(ordinary.files.find(file => file.path === 'main.tower')).toEqual(oldFiles.get(ordinaryId)[0]);
  expect(ordinary.files.some(file => file.path.endsWith('.wgsl'))).toBe(false);

  // ZIP Open assigns a fresh ID. Match the archived shader with a personal
  // application and an unrelated file already present in the archive.
  const legacy = oldFiles.get('example:gpu_vertex_color').map(file => ({...file}));
  legacy[0].text = '// personal application\n' + legacy[0].text;
  legacy.push({path:'notes.txt', text:'kept with the project'});
  const renamed = {...ordinary, name:'Renamed archive', runtime:'graphics', files:legacy, active:'draw.wgsl', stdin:'saved input'};
  await page.locator('#file').setInputFiles({name:'renamed.zip', mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(renamed).arrayBuffer())});
  await expect(page.locator('#project-kind option:checked')).toHaveText(renamed.name);
  await expect(page.locator('#file-tree button[data-path="draw.shader.json"]')).toBeVisible();
  const migrated = await savedProject(page);
  expect(migrated.files).toContainEqual(legacy[0]);
  expect(migrated.files).toContainEqual(legacy[2]);
  expect(migrated.files.some(file => file.path.endsWith('.wgsl'))).toBe(false);
  expect(migrated.stdin).toBe(renamed.stdin);
  await page.locator('#execute').click();
  await checkPixels(canvas, [[0.20,0.25],[0.80,0.75]], ['c50b39ff','119bf5ff']);

  migrated.name = 'Mixed shaders';
  migrated.files.push({path:'archive/custom.WGSL', text:edited});
  await page.locator('#file').setInputFiles({name:'mixed.zip', mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(migrated).arrayBuffer())});
  await expect(page.locator('#project-kind option:checked')).toHaveText(migrated.name);
  await page.evaluate(() => { window.shaderCalls = {}; });
  await page.locator('#execute').click();
  await expect(page.locator('#project-output')).toContainText('archive/custom.WGSL: archived WGSL cannot run');
  await expect.poll(() => page.evaluate(() => window.shaderCalls)).toEqual({
    interpreter:[0,0], fast:[0,0], llvm:[0,0],
  });
  receipts.mixed = {diagnostic:await page.locator('#project-output').innerText(), calls:await page.evaluate(() => window.shaderCalls)};
  await info.attach('shader-execution.json', {body:JSON.stringify(receipts), contentType:'application/json'});
});

test('an ordinary saved graphics program executes in Graph, Fast and Wasm', device, async ({page}) => {
  test.setTimeout(120000);
  await page.addInitScript(() => {
    window.comparedPixels = {};
    window.Worker = class extends Worker {
      constructor(...args) {
        super(...args);
        this.addEventListener('message', ({data}) => {
          const image = data.graphicsFrame?.bitmap;
          if (!image) return;
          const probe = new OffscreenCanvas(1,1).getContext('2d');
          probe.drawImage(image, Math.floor(image.width/4), Math.floor(image.height/4), 1,1, 0,0,1,1);
          window.comparedPixels[data.backend] = Array.from(probe.getImageData(0,0,1,1).data);
        });
      }
    };
  });
  await openGraphics(page, 'gpu_indirect');
  const project = await savedProject(page);
  project.id = crypto.randomUUID();
  project.name = 'Indirect comparison';
  project.runtime = 'program';
  // Exercise Open on a ZIP from the previous release before any reload.
  const provider = 'library/graphics/providers/webgpu_browser';
  project.builtins[provider] = project.baseline[provider] =
    '// The Playground supplies these imports at its WebIDL command bridge.\nimport .gpu;\n';
  // Mix a browser-native copy with the shared compute and draw operations.
  const main = project.files.find(file => file.path === 'main.tower');
  const rawDraw = new URL('../../../scaffolding/examples/playground_indirect/draw.wgsl', import.meta.url);
  project.files = [main, {path:'draw.wgsl', text:await readFile(rawDraw, 'utf8')}];
  main.text = main.text.replace('import tower;', 'import tower; import library.graphics.providers.webgpu_browser as native;')
    .replace('gpu_copy_buffer(frame, command', 'native.webgpu_encoder_copy_buffer(native.browser_native_encoder(frame), command');
  await page.locator('#file').setInputFiles({name:'compare.zip', mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  await expect(page.locator('#project-kind option:checked')).toHaveText(project.name);
  await expect(page.locator('#file-tree button[data-path="draw.shader.json"]')).toBeVisible();
  expect((await savedProject(page)).files.some(file => file.path.endsWith('.wgsl'))).toBe(false);
  await page.locator('#execute').click();
  await expect(page.locator('#execution-status')).toHaveText('Finished · backends match', {timeout:60000});
  await expect(page.locator('#guest-run')).toContainText('3 vertices');
  const pixel = [245,145,54,255];
  expect(await page.evaluate(() => window.comparedPixels)).toEqual({interpreter:pixel, fast:pixel, llvm:pixel});
  const canvas = page.locator('#graphics-canvas');
  const shot = png.PNG.sync.read(await canvas.screenshot({scale:'css'}));
  const offset = 4 * (Math.floor(shot.height / 4) * shot.width + Math.floor(shot.width / 4));
  expect(shot.data.subarray(offset, offset+4).toString('hex')).toBe('f59136ff');
  await page.locator('#file-tree button[data-path="count.tower"]').click();
  await changeSource(page, 'enabled * 3', 'enabled * 0');
  await page.evaluate(() => { window.comparedPixels = {}; });
  await page.locator('#execute').click();
  await expect(page.locator('#execution-status')).toHaveText('Finished · backends match', {timeout:60000});
  const clear = [17,34,51,255];
  expect(await page.evaluate(() => window.comparedPixels)).toEqual({interpreter:clear, fast:clear, llvm:clear});
  await expect(page.locator('#guest-run')).toContainText('0 vertices');
});

test('frozen WebGPU modules survive ZIP Open and both workers recompile stale or forged output', device, async ({page}, info) => {
  test.setTimeout(150000);
  const receipts = {};
  await openGraphics(page, 'gpu_perspective');
  const reference = await readFile(new URL('../fixtures/perspective/perspective.rgba',import.meta.url));
  const canvas = page.locator('#graphics-canvas');
  async function run(label, expected) {
    await page.evaluate(() => { window.shaderCompiles = {}; window.shaderCalls = {}; window.presentedAdapter = null; });
    await page.locator('#execute').click();
    await checkPresentedDevice(canvas);
    await expect.poll(async () => (await captureFrame(canvas)).data.equals(reference),{timeout:45000}).toBe(true);
    await expect.poll(() => page.evaluate(() => window.shaderCompiles)).toEqual(expected);
    receipts[label] = await page.evaluate(() => ({
      shaderCompiles:window.shaderCompiles, webgpu:window.shaderCalls, adapter:window.presentedAdapter,
    }));
  }
  async function open(project, name) {
    project.name = name;
    await page.locator('#file').setInputFiles({name:'gpu.zip', mimeType:'application/zip',
      buffer:Buffer.from(await exportProject(project).arrayBuffer())});
    await expect(page.locator('#project-kind option:checked')).toHaveText(name);
  }
  await run('catalog', {interpreter:0, fast:0, llvm:0});
  const download = page.waitForEvent('download');
  await page.locator('#save').click();
  const stock = await importProject(new Blob([await readFile(await (await download).path())]));
  expect(stock.files.some(file => /\.wgsl$/i.test(file.path))).toBe(false);
  expect(stock.shaderPackage.modules).toHaveLength(2);
  expect(stock.shaderPackage.target).toMatchObject({applicationTarget:'wasm32-unknown-unknown', graphicsApi:'webgpu'});
  await page.locator('#build-targets summary').click();
  for (const id of ['interpreter','fast','wasm']) await page.locator('#target-' + id).uncheck();
  await page.locator('#build-targets summary').click();
  await open(stock, 'Frozen ZIP');
  await run('zip', {graphics:0});
  // Both viewports present the reopened ZIP. Archive invalidation depends on
  // the worker transport, so exercise each set of invalid inputs once.
  if (info.project.use.isMobile) {
    const forged = structuredClone(stock);
    const module = forged.shaderPackage.modules[0];
    module.wgsl = 'archived text must never reach WebGPU';
    module.sha256 = createHash('sha256').update(module.wgsl).digest('hex');
    await open(forged, 'Forged ZIP');
    await run('forged', {graphics:1});
    const otherApi = structuredClone(stock);
    otherApi.shaderPackage.target.graphicsApi = 'vulkan';
    await open(otherApi, 'Different API');
    await page.locator('#execute').click();
    const output = page.locator('#project-output');
    await expect(output).toContainText('Graphics imports require the browser WebGPU WGSL target');
    receipts.wrongApi = await output.innerText();
    const receiptRoute = '**/shader-receipts.json';
    await page.context().route(receiptRoute, route => route.fulfill({contentType:'application/json', body:'{}'}));
    await open(stock, 'Damaged receipt');
    await run('receiptMismatch', {graphics:2});
    await page.context().unroute(receiptRoute);
  } else {
    await page.locator('#build-targets summary').click();
    for (const id of ['interpreter','fast','wasm']) await page.locator('#target-' + id).check();
    await page.locator('#build-targets summary').click();
    const edited = structuredClone(stock);
    edited.builtins['library/graphics/gpu'] += '\n// Edited project library.\n';
    await open(edited, 'Edited import');
    await run('importEdit', {interpreter:2, fast:2, llvm:2});
    delete stock.shaderPackage.modules;
    await open(stock, 'Missing package');
    await run('missing', {interpreter:2, fast:2, llvm:2});
  }
  await info.attach('frozen-shader-paths.json', {body:JSON.stringify(receipts), contentType:'application/json'});
});

async function observeFrameWorker(page, dedicated = false) {
  await page.addInitScript(observeFrameReplies);
  await page.context().route(dedicated ? '**/graphics-worker.js' : '**/execution-worker.js', async route => {
    const response = await route.fetch({maxRetries:1});
    await route.fulfill({response,body:'(' + traceAdapter.toString() + ')();\n(' +
      traceFrameResources.toString() + ')();\n' + await response.text()});
  });
}

async function openFrameFixture(page, dedicated = false) {
  await observeFrameWorker(page, dedicated);
  await openGraphics(page, 'gpu_indirect');
  if (dedicated) {
    await page.locator('#build-targets summary').click();
    for (const id of ['interpreter','fast','wasm']) await page.locator('#target-' + id).uncheck();
    await page.locator('#build-targets summary').click();
  }
  return readFile(new URL('../../../scaffolding/examples/playground_webgpu/frame_readbacks.tower', import.meta.url),'utf8');
}

const boundDocuments = ['core-instructions','fast-disassembly','llvm-before','llvm-after','wasm-disassembly'];

async function boundResults(page, info, label, output, colors) {
  const frame = await checkPixels(page.locator('#graphics-canvas'), [[.2,.25],[.8,.75],[.5,.5]], colors, info.outputPath(label + '.png'));
  await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
  const receipt = '6 vertices · 64 × 32';
  await expect(page.locator('#project-output')).toHaveText(receipt);
  const panes = {};
  for (const [pane,stdout] of [['interpreter-column','execution-output'],['fast-column','fast-output'],['wasm-column','llvm-output']]) {
    const column = page.locator('#' + pane);
    const status = column.locator('.graphics-status');
    await expect(status).toBeVisible();
    panes[pane] = {receipt:await status.innerText(), stdout:await page.locator('#' + stdout).textContent(),
      diagnostics:await column.getByRole('alert').allTextContents()};
    expect(panes[pane], label + ' ' + pane).toEqual({receipt, stdout:output, diagnostics:[]});
  }
  await expect(page.locator('#diagnostic')).toBeHidden();
  await expect(page.locator('#editor-error')).toBeHidden();
  await expect(page.locator('#project-kind')).toHaveValue('example:gpu_vertex_color');
  const hashes = {};
  for (const id of boundDocuments) {
    await expect(page.locator('#' + id)).toBeVisible();
    const contents = await outputText(page, id);
    expect(contents, id).toMatch(/\S/);
    hashes[id] = createHash('sha256').update(contents).digest('hex');
  }
  const state = {panes, documents:hashes, pixels:createHash('sha256').update(frame).digest('hex')};
  await info.attach(label + '.json', {body:JSON.stringify(state), contentType:'application/json'});
  return state;
}

test('Guarded word transform executes its checked import and reopens its saved packet', {...device, tag:'@mobile-only'}, async ({page}, info) => {
  test.setTimeout(120000);
  await observeFrameWorker(page);
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#auto-execute').uncheck();
  await page.locator('#build-targets summary').click();
  await page.locator('#record-script').uncheck();
  await page.locator('#build-targets summary').click();
  await page.locator('#project-kind').selectOption('example:gpu_compute');
  await page.locator('#file-tree button[data-path="transforms.tower"]').click();
  const project = await savedProject(page);
  const {files, shaderPackage} = project;
  expect(files.every(f => f.path.endsWith('.tower'))).toBe(true);
  expect(shaderPackage.imports).toEqual([{source:'webgpu/selected.tower',symbol:'selected_mix',stage:'compute'}]);
  const installed = (await (await page.request.get('/examples.json')).json()).find(p => p.id === project.id);
  expect(files).toEqual(installed.files);
  expect(shaderPackage).toEqual(installed.shaderPackage);
  const [stock] = shaderPackage.modules;
  expect(stock.reads).toContain('transforms.tower');
  const root = new URL('../../../scaffolding/examples/shader_compute/webgpu/',import.meta.url);
  const original = await readFile(new URL('expected.bin',root));
  const edited = await readFile(new URL('edited.bin',root));
  const digest = bytes => createHash('sha256').update(bytes).digest('hex');
  async function execute(label, packet, selectors) {
    await page.evaluate(() => {
      window.frameReplies = []; window.shaderCalls = {}; window.importTraces = {}; window.traceShaderImports = true;
    });
    await page.locator('#execute').click();
    const expected = packet ? 'Finished · backends match' : /Failed/;
    await expect(page.locator('#execution-status')).toHaveText(expected, {timeout:45000});
    const result = await page.evaluate(() => ({frames:window.frameReplies, calls:window.shaderCalls,
      stages:window.importTraces, compiler:window.shaderCompiles, diagnostic:document.querySelector('#project-output').innerText}));
    await info.attach(label + '-gpu.json', {body:JSON.stringify(result), contentType:'application/json'});
    expect(Object.keys(result.calls).sort()).toEqual(['fast','interpreter','llvm']);
    for (const [backend, counts] of Object.entries(result.calls)) {
      expect(counts).toEqual(packet ? [1,1] : [0,0]);
      expect(result.compiler[backend]).toBe(selectors.length);
      expect(result.stages[backend].selectors).toEqual(selectors);
      if (!packet) continue;
      const trace = result.stages[backend];
      expect(trace.adapter.isFallbackAdapter).toBe(false);
      expect(trace.completed).toBeGreaterThan(0);
      const frame = result.frames.find(f => f.backend === backend);
      expect(frame.summary).toBe('Compute submission complete');
      const ops = frame.events.map(e => e.op);
      expect(ops.indexOf('queue done')).toBeGreaterThan(ops.indexOf('submit'));
      expect(ops.indexOf('read')).toBeGreaterThan(ops.indexOf('queue done'));
      expect(frame.events.filter(e => e.op === 'read').map(e => e.value)).toEqual([[...packet]]);
      expect(trace.pipeline.entry).toBe('main');
      if (packet === original) expect(trace.pipeline.wgsl).toBe(stock.wgsl);
      else expect(trace.pipeline.wgsl).not.toBe(stock.wgsl);
    }
    if (!packet) expect(result.diagnostic).toContain('transforms.tower');
    else {
      const artifact = (await savedProject(page)).shaderPackage.modules[0];
      expect(artifact.sha256).toBe(digest(result.stages.llvm.pipeline.wgsl));
      expect(artifact.wgsl).toBe(result.stages.llvm.pipeline.wgsl);
    }
  }
  await execute('stock', original, []);
  await changeSource(page, 'x * 17', 'x * 19');
  await execute('edited', edited, ['selected_mix']);
  await changeSource(page, 'x * 19', 'x / (x | 1)');
  await execute('rejected', undefined, ['selected_mix']);
  await changeSource(page, 'x / (x | 1)', 'x * 17');
  await execute('restored', original, ['selected_mix']);
  const download = page.waitForEvent('download');
  await page.locator('#save').click();
  const zip = info.outputPath('guarded.zip');
  await (await download).saveAs(zip);
  const exported = await importProject(new Blob([await readFile(zip)]));
  expect(exported.files).toEqual(files);
  expect(exported.shaderPackage).toEqual(shaderPackage);
  const chooser = page.waitForEvent('filechooser');
  await page.locator('#open').click();
  await (await chooser).setFiles(zip);
  await expect(page.locator('#project-kind')).not.toHaveValue('example:gpu_compute');
  await expect(page.locator('#record-script')).not.toBeChecked();
  await execute('reopened', original, []);
});

async function openManualFrameEditor(page) {
  await observeFrameWorker(page);
  await page.addInitScript(() => localStorage.setItem('tower-auto-execute-v1', 'false'));
  await page.goto('/');
}

test('a retired compute readback error leaves the current Bound results intact', device, async ({page}, info) => {
  test.setTimeout(90000);
  await openManualFrameEditor(page);
  const fixture = new URL('../../../scaffolding/examples/shader_compute/', import.meta.url);
  let zip = process.env.TOWER_TEST_COMPUTE_ZIP;
  if (!zip) {
    await page.locator('#project-kind').selectOption('example:gpu_compute');
    await expect(page.locator('#filename')).toContainText('guarded.tower');
    const project = await savedProject(page);
    zip = {name:'compute.zip', mimeType:'application/zip', buffer:Buffer.from(await exportProject(project).arrayBuffer())};
  }
  const chooser = page.waitForEvent('filechooser');
  await page.locator('#open').click();
  await (await chooser).setFiles(zip);
  await expect(page.locator('#project-kind')).not.toHaveValue('example:gpu_compute');
  await expect(page.locator('#project-kind option:checked')).toHaveText('Guarded word transform');
  const batch = page.locator('#file-tree button[data-path="webgpu/word_batch.tower"]');
  const hasBatch = await batch.count();
  const transform = hasBatch ? 'transform' : 'mix_word';
  if (hasBatch) await batch.click();
  const call = transform + '(input.words[i])';
  await changeSource(page, '= ' + call + ';', '= ' + call + ' + 1;');
  await observePendingDraw(page, 'readback');
  const execute = page.locator('#execute');
  await execute.click();
  const mismatch = 'GPU readback differs at byte 256: expected 18, received 17';
  for (const id of ['fast-error','llvm-error']) {
    const error = page.locator('#' + id);
    await expect(error).toContainText(mismatch, {timeout:45000});
    await expect(error).toBeVisible();
  }
  await page.waitForFunction(() => window.pendingDraw.events.includes('map pending'), undefined, {timeout:10000});
  const oldId = await page.evaluate(() => window.pendingDraw.id);
  await expect(page.locator('#interpreter-column .graphics-status')).toHaveText('Drawing…');

  await select(page, 'gpu_vertex_color');
  for (const id of boundDocuments) expect(await outputText(page, id), id).toBe('');
  await changeSource(page, 'gpu_present(frame);', 'gpu_present(frame);\nprint(6432);');
  await execute.click();
  const results = label => boundResults(page, info, label, '6432\n', ['c50b39ff','119bf5ff','112233ff']);
  const before = await results('before');
  const draws = await page.evaluate(() => window.frameReplies.filter(r => r.image !== undefined));
  expect(draws.map(r => r.backend).sort()).toEqual(['fast','interpreter','llvm']);
  expect(new Set(draws.map(r => r.id)).size).toBe(1);
  for (const draw of draws) {
    expect(draw.id).not.toBe(oldId);
    expect(draw.adapter).toMatchObject({isFallbackAdapter:false});
  }
  expect(await page.evaluate(() => window.frameReplies.some(r => r.heldWorker))).toBe(false);
  await page.evaluate(() => window.pendingDraw.release());
  await page.waitForFunction(id => window.frameReplies.some(r => r.heldWorker && r.id === id) &&
    window.pendingDraw.events.includes('held device destroyed'), oldId);
  const late = await page.evaluate(id => window.frameReplies.find(r => r.heldWorker && r.id === id), oldId);
  await info.attach('transition.json', {body:JSON.stringify({oldId, late, drawId:draws[0].id, viewport:page.viewportSize(),
    events:await page.evaluate(() => window.pendingDraw.events)}), contentType:'application/json'});
  expect(late).toMatchObject({backend:'interpreter', error:mismatch, readbackAdapter:{isFallbackAdapter:false}});
  expect(late.events.filter(e => e.op === 'capture')).toHaveLength(0);
  const packet = await readFile(new URL('webgpu/expected.bin', fixture));
  expect(late.events.filter(e => e.op === 'read').map(e => e.value)).toEqual([[...packet]]);
  await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
  expect(await results('after')).toEqual(before);
});

test('a retired Bound frame cannot replace the edited draw in the same project', device, async ({page, browser}, info) => {
  test.setTimeout(90000);
  async function openBound(tab) {
    await openManualFrameEditor(tab);
    await select(tab, 'gpu_vertex_color');
    await tab.evaluate(() => { window.frameRequests = []; });
  }
  await openBound(page);
  const stock = await outputText(page, 'editor');
  const original = stock.replace('gpu_present(frame);', 'gpu_present(frame);\nprint(6432);');
  const edited = original.replace('swap_colors = false', 'swap_colors = true').replace('print(6432)', 'print(3264)');
  const colors = ['119bf5ff','c50b39ff','112233ff'];
  const results = (tab, label) => boundResults(tab, info, label, '3264\n', colors);
  async function coldControl(tab) {
    await changeSource(tab, stock, edited);
    await tab.locator('#execute').click();
    const control = await results(tab, 'cold');
    const coldTrace = await tab.evaluate(() => ({requests:window.frameRequests, replies:window.frameReplies}));
    await info.attach('cold-trace.json', {body:JSON.stringify(coldTrace), contentType:'application/json'});
    expect(coldTrace.requests.map(r => r.source)).toEqual([edited, edited, edited]);
    return control;
  }
  if (info.project.use.isMobile) {
    await coldControl(page);
    const frame = await captureFrame(page.locator('#graphics-canvas'));
    expect([frame.width,frame.height]).toEqual([64,32]);
    expect(createHash('sha256').update(frame.data).digest('hex')).toBe(swappedBoundDigest);
    return;
  }
  await changeSource(page, stock, original);
  await observePendingDraw(page);
  const execute = page.locator('#execute');
  await execute.click();
  await page.waitForFunction(() => window.pendingDraw.held);
  const oldId = await page.evaluate(() => window.pendingDraw.id);
  for (const id of ['fast-output','llvm-output']) await expect(page.locator('#' + id)).toHaveText('6432');
  await expect(execute).toBeDisabled();
  await changeSource(page, original, edited);
  await expect(page.locator('#execution-status')).toHaveText('Cancelled by edit');
  await execute.click();

  const before = await results(page, 'edited');
  const newId = await page.evaluate(() => window.frameRequests.at(-1).id);
  expect(newId).toBeGreaterThan(oldId);
  const snapshot = () => page.evaluate(() => ({requests:window.frameRequests, replies:window.frameReplies,
    events:window.pendingDraw.events, time:performance.now()}));
  const held = await snapshot();
  expect(held.replies.filter(r => r.id === newId).map(r => r.backend).sort()).toEqual(['fast','interpreter','llvm']);
  expect(held.replies.some(r => r.heldWorker)).toBe(false);
  await page.evaluate(() => window.pendingDraw.release());
  await page.waitForFunction(() => window.frameReplies.some(r => r.heldWorker) &&
    window.pendingDraw.events.includes('held device destroyed'));
  await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
  const released = await snapshot();
  await info.attach('bound-transition.json', {body:JSON.stringify({oldId, newId, held, released}), contentType:'application/json'});
  expect(released.events.slice(held.events.length)).toEqual(['held device destroyed']);
  for (const [id, source] of [[oldId, original], [newId, edited]]) {
    const requests = released.requests.filter(r => r.id === id);
    expect(requests.map(r => r.backend).sort()).toEqual(['fast','interpreter','llvm']);
    const replies = released.replies.filter(r => r.id === id);
    expect(replies).toHaveLength(3);
    for (const request of requests) {
      expect(request).toMatchObject({entry:'playground_vertex_color/webgpu.tower', source});
      const reply = replies.find(r => r.backend === request.backend && r.worker === request.worker);
      const graph = request.backend === 'interpreter';
      expect(reply).toMatchObject({heldWorker:graph && id === oldId, status:'done', closes:1,
        presents:Number(graph && id === newId), adapter:{isFallbackAdapter:false}, summary:'6 vertices · 64 × 32'});
      expect(reply.events.filter(e => e.op === 'submit')).toHaveLength(1);
      expect(reply.events.filter(e => e.op === 'queue done')).toHaveLength(1);
      expect(reply.image).toBeDefined();
      expect(reply.events.filter(e => e.op === 'capture').map(e => e.id)).toEqual([reply.image]);
    }
  }
  expect(await results(page, 'released')).toEqual(before);

  const cold = await browser.newContext();
  try {
    await installArchivedCatalog(cold);
    const tab = await cold.newPage();
    await tab.addInitScript(observePresentation);
    await openBound(tab);
    expect(tab.viewportSize()).toEqual(page.viewportSize());
    expect((await coldControl(tab)).pixels).toBe(before.pixels);
  } finally { await cold.close(); }
});

function checkFrameResources(reply, submissions, markers, returned) {
  const {events} = reply;
  const named = op => events.filter(event => event.op === op);
  const ids = op => named(op).map(event => event.id);
  expect(named('submit')).toHaveLength(submissions);
  expect(named('capture')).toHaveLength(submissions);
  expect(named('queue done')).toHaveLength(1);
  const completed = events.indexOf(named('queue done')[0]);
  expect(completed).toBeGreaterThan(events.indexOf(named('submit').at(-1)));
  for (const read of named('read')) expect(events.indexOf(read)).toBeGreaterThan(completed);
  expect(named('read').map(event => event.value)).toEqual(markers);
  expect(ids('destroy').sort()).toEqual(ids('buffer').sort());
  for (const {id} of named('buffer')) {
    const uses = events.filter(event => event.id === id);
    expect(uses.at(-1).op).toBe('destroy');
    if (uses.some(event => event.op === 'read'))
      expect(uses.map(event => event.op)).toEqual(['buffer','read','unmap','destroy']);
  }
  expect(named('release device')).toHaveLength(1);
  expect(events.at(-1).op).toBe('release device');
  const captures = ids('capture');
  expect(ids('close')).toEqual(returned ? captures.slice(0,-1) : captures);
  expect(reply.image).toBe(returned ? captures.at(-1) : undefined);
  expect(reply.closes).toBe(returned ? 1 : 0);
}

const firstPacket = [3,0,0,0,17,0,0,0,0,0,0,0];
const lastPacket = [0,0,0,0,0,0,0,0,34,0,0,0];

// Present both frames on each viewport and worker transport. The packet bytes,
// error offsets and resource lifetimes are independent of viewport dimensions.
for (const {dedicated, desktop, mobile} of [
  {dedicated:false, desktop:['one frame', 'two frames', 'first mismatch'],
    mobile:['two frames', 'second mismatch', 'unfinished frame']},
  {dedicated:true, desktop:['two frames'], mobile:['two frames', 'first mismatch']},
]) {
  test('frame readbacks · ' + (dedicated ? 'dedicated graphics' : 'execution backends'), device, async ({page}, info) => {
    const variants = info.project.use.isMobile ? mobile : desktop;
    const variantTimeout = info.timeout;
    test.setTimeout(variantTimeout * variants.length);
    const fixture = await openFrameFixture(page, dedicated);
    const stockSource = await outputText(page,'editor');
    const stock = await savedProject(page);
    // Opening the same pristine ZIP creates a new project ID and retires the
    // previous project's execution and canvas through selectProject.
    const archive = Buffer.from(await exportProject(stock).arrayBuffer());
    const picker = page.locator('#project-kind');
    let projectId = await picker.inputValue(), replyCount = 0;
    for (const variant of variants) await test.step(variant, async () => {
      await page.locator('#file').setInputFiles({name:'frame.zip', mimeType:'application/zip', buffer:archive});
      await expect(picker).not.toHaveValue(projectId);
      projectId = await picker.inputValue();
      await expect(page.locator('#filename')).toHaveText('main.tower');
      await expect(page.locator('#project-output')).toBeEmpty();
      let source = fixture;
      if (variant === 'one frame') source = source.replace('draw_frame(false, 34, 34);','');
      if (variant === 'first mismatch') source = source.replace('17, 17','17, 19');
      if (variant === 'second mismatch') source = source.replace('34, 34','34, 37');
      const unfinished = variant === 'unfinished frame';
      if (unfinished) source = source.replace('gpu_present(frame);','if !first { gpu_shader(frame, "absent"); } gpu_present(frame);');
      await changeSource(page,stockSource,source);
      const single = variant === 'one frame';
      const expected = variant === 'first mismatch' ? 'GPU readback differs at byte 4: expected 19, received 17' :
        variant === 'second mismatch' ? 'GPU readback differs at byte 8: expected 37, received 34' :
        unfinished ? 'Missing project shader absent.wgsl' : undefined;
      const start = performance.now();
      await page.locator('#execute').click();
      await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','false',{timeout:45000});
      const elapsed = performance.now() - start;
      const output = await page.locator('#project-output').innerText();
      const replies = await page.evaluate(offset => window.frameReplies.slice(offset), replyCount);
      replyCount += replies.length;
      await info.attach(variant + ' frame-observations.json',{body:JSON.stringify({projectId,elapsed,output,replies}),contentType:'application/json'});
      expect(output).toBe(expected ?? ((single ? 3 : 0) + ' vertices · 64 × 32'));
      if (!expected) {
        await checkPixels(page.locator('#graphics-canvas'),[[0.25,0.25],[0.75,0.75]],
          single ? ['f59136ff','000000ff'] : ['112233ff','112233ff']);
      }
      expect(replies.map(r => r.backend).sort()).toEqual(dedicated ? ['graphics'] : ['fast','interpreter','llvm']);
      for (const reply of replies) {
        const packets = unfinished ? [] : single || variant === 'first mismatch' ? [firstPacket] : [firstPacket,lastPacket];
        checkFrameResources(reply,single || unfinished ? 1 : 2,packets,!expected);
        expect(reply.error).toBe(expected);
      }
    }, {timeout:variantTimeout});
  });
}

test('cancelling a two-frame Execute drains its worker and discards the last bitmap', device, async ({page},info) => {
  const source = await openFrameFixture(page);
  await changeSource(page,await outputText(page,'editor'),source);
  await observePendingDraw(page);
  await page.locator('#execute').click();
  await page.waitForFunction(() => window.pendingDraw.held);
  await page.locator('#project-kind').selectOption('example:foreach');
  await expect(page.locator('#filename')).toHaveText('foreach.tower');
  const boundary = await page.evaluate(() => {
    const boundary = window.pendingDraw.events.length;
    window.pendingDraw.release();
    return boundary;
  });
  await page.waitForFunction(() => window.frameReplies.some(reply => reply.backend === 'interpreter' && reply.closes === 1));
  await page.waitForFunction(() => window.pendingDraw.events.includes('held device destroyed'));
  const {reply,events,adapter} = await page.evaluate(() => ({
    reply:window.frameReplies.find(reply => reply.backend === 'interpreter'),
    events:window.pendingDraw.events,adapter:window.presentedAdapter
  }));
  await info.attach('retired-frame.json',{body:JSON.stringify({reply,events,boundary}),contentType:'application/json'});
  expect(events.slice(boundary)).toEqual(['held device destroyed']);
  expect(adapter).toBeNull();
  checkFrameResources(reply,2,[firstPacket,lastPacket],true);
});
