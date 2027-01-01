// Runs Tower programs as web pages. TOWER_PAGES names the folder with the programs, see
// scaffolding/check/area_browser.tower. The old check builds them in build/pages.
import http from 'node:http';
import path from 'node:path';
import {readFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {test, expect} from './failure-diagnostics.mjs';
import {browserOptions, chooseAdapter} from './gpu-browser.mjs';

const pages = (process.env.TOWER_PAGES ?? fileURLToPath(new URL('../../../build/pages', import.meta.url))) + '/';

// An ordinary server for the folder. Each program's page is the same page.html.
const server = http.createServer(async ({url, headers}, response) => {
  const name = decodeURIComponent(new URL(url, 'http://localhost').pathname.slice(1)), kind = path.extname(name);
  const file = name.includes('..') ? undefined : await readFile(pages + (kind === '.html' ? 'page.html' : name)).catch(() => undefined);
  const [, first, last] = /^bytes=(\d+)-(\d+)$/.exec(headers.range) ?? [];
  if (!file || first >= file.length) return response.writeHead(file ? 416 : 404).end();
  response.writeHead(first ? 206 : 200, {'Content-Type': {'.html': 'text/html', '.wasm': 'application/wasm'}[kind] ?? 'application/octet-stream',
    ...first && {'Content-Range': `bytes ${first}-${Math.min(last, file.length - 1)}/${file.length}`}});
  response.end(first ? file.subarray(first, +last + 1) : file);
});
test.use({ownContext:true});   // other servers and other programs than those of the site
let site, lines;
test.beforeAll(async () => {
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  site = `http://127.0.0.1:${server.address().port}/`;
});
test.afterAll(() => { server.close(); server.closeAllConnections(); });
test.beforeEach(({context}) => {
  lines = [];
  context.on('console', message => lines.push(message.text()));
});
// The page keeps its program's exit status, or the error that stopped it, in a promise.
async function run(page, address, last) {
  await page.goto(site + address);
  expect(await page.evaluate(() => program)).toBe(0);
  expect(lines.at(-1)).toMatch(last);
}

for (const [address, last] of [['window_conformance.html', /^PASS window/],
  ['audio_conformance.html', /^PASS audio/], ['gpu_device_conformance.html', /^PASS GPU/]]) {
  test('runs ' + address + ' @desktop-only', ({page}) => run(page, address, last));
}

test('runs the GPU program after a probe without an adapter @desktop-only', async ({playwright}) => {
  const hardwareArgs = ['--disable-gpu', '--disable-software-rasterizer'];
  await expect(chooseAdapter({adapter:'software', required:true})).rejects.toThrow('TOWER_REQUIRE_GPU=1');
  // Exercise automatic fallback even when the main run has selected an adapter.
  const chosen = await chooseAdapter({hardwareArgs, adapter:'hardware', required:false});
  expect(chosen.adapter).toBe('software');
  const {channel, launchOptions} = browserOptions(chosen.adapter);
  const browser = await playwright.chromium.launch({channel, ...launchOptions});
  try {
    const page = await browser.newPage();
    page.on('console', message => lines.push(message.text()));
    await run(page, 'gpu_device_conformance.html', /^PASS GPU/);
    expect(await page.evaluate(async () => (await navigator.gpu.requestAdapter()).info.isFallbackAdapter)).toBe(true);
  } finally {
    await browser.close();
  }
});

test('reads and stores files, also when requests fail or storage is full @desktop-only', async ({page}) => {
  const tried = new Set(), session = await page.context().newCDPSession(page);
  await page.route(/request%20content/, route => tried.has(route.request().url())
    ? route.continue() : (tried.add(route.request().url()), route.abort()));
  await session.send('Storage.overrideQuotaForOrigin', {origin: site, quotaSize: 5000000});
  for (const word of ['first', 'full', 'second']) await run(page, 'requests_conformance.html?' + word, /^PASS requests/);
  // 133 small files and 4 others. A request that is cancelled early asks for nothing.
  expect(tried.size).toBeGreaterThanOrEqual(137);
});

test('keeps what a program saves while its page closes @desktop-only', async ({page, context}) => {
  for (const [kept, leave] of [['nothing', () => page.reload()], ['x', () => page.goto('about:blank')], ['xx', () => page.close()], ['xxx']]) {
    if (page.isClosed()) page = await context.newPage();
    if (kept !== 'x') await page.goto(site + 'closing_conformance.html');
    await expect.poll(() => lines.at(-1)).toBe(kept);
    await leave?.();
  }
});

test('says why nothing can be drawn @desktop-only', async ({page, context}) => {
  await page.goto(site + 'screen_picture.html');
  await expect.poll(() => lines.length).toBeGreaterThan(0);   // the name of the GPU
  await expect(page.getByRole('alert')).toHaveCount(0);
  const other = await context.newPage();
  await other.addInitScript(() => Object.defineProperty(navigator, 'gpu', {value:undefined}));
  await other.goto(site + 'screen_picture.html');
  await expect(other.getByRole('alert')).toContainText(/^Test picture.*WebGPU/s);
});

test('shows why a program stopped @desktop-only', async ({page}) => {
  await page.goto(site + 'requests_conformance.html');
  await expect(page.getByRole('alert')).toContainText('needs the argument first, second or full');
});

test('reports keys, text, buttons, the wheel and the size @desktop-only', async ({page}) => {
  await page.setViewportSize({width: 800, height: 600});
  await page.goto(site + 'window_report.html');
  // Each step is what a user does and the lines that the program must print for it.
  for (const [act, ...wanted] of [
    [() => page.setViewportSize({width: 700, height: 500}), 'size 700 500 scale 100'],
    [() => page.keyboard.press('a'), 'press A', 'type 97', 'release A'],
    [() => page.keyboard.press('Shift+B'), 'press LeftShift', 'press B', 'type 66', 'release B', 'release LeftShift'],
    [() => page.mouse.move(100, 50).then(() => page.mouse.move(110, 40)), 'move 10 -10 at 110 40'],
    [() => page.mouse.click(200, 200), 'button press 1 200 200', 'button release 1 200 200'],
    [() => page.mouse.wheel(0, 120), 'wheel 0 -100'],
  ]) {
    lines.length = 0;
    await act();
    await expect.poll(() => wanted.filter(line => !lines.includes(line))).toEqual([]);
  }
  await page.keyboard.press('q');
  expect(await page.evaluate(() => program)).toBe(0);
});
