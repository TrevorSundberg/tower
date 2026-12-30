// Browser host for bridge_checks.tower: serves scaffolding/ under a strict
// Content-Security-Policy and runs the checks headless in each named browser,
// once in an ordinary page and once in a cross-origin isolated page (where
// SharedArrayBuffer exists).
// Usage: node browsers.mjs bridge_checks.wasm [chromium|chrome|msedge|firefox|webkit ...]
// The other modules are read from the directory of bridge_checks.wasm.
// TOWER_PLAYWRIGHT names the playwright module (default: the playground's).
import {createServer} from 'node:http';
import {readFile} from 'node:fs/promises';
import {dirname, extname, join, normalize, resolve} from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
import {browserOptions, chooseAdapter} from '../../../playground/tests/browser/gpu-browser.mjs';

const root = fileURLToPath(new URL('../../', import.meta.url));
const wasm = resolve(process.argv[2]);
const modules = new Map([['/bridge_checks.wasm', wasm]]);
for (const name of ['fiber_checks', 'await_checks', 'mixed_checks']) modules.set(`/${name}.wasm`, join(dirname(wasm), name + '.wasm'));
const names = process.argv.length > 3 ? process.argv.slice(3) : ['chromium'];
const module = process.env.TOWER_PLAYWRIGHT ? pathToFileURL(process.env.TOWER_PLAYWRIGHT).href :
  new URL('../../../playground/node_modules/playwright/index.mjs', import.meta.url).href;
const playwright = await import(module);
const policy = "default-src 'none'; script-src 'self' 'wasm-unsafe-eval'; worker-src 'self'; connect-src 'self'";
const isolation = {'cross-origin-opener-policy': 'same-origin', 'cross-origin-embedder-policy': 'require-corp'};
const types = {'.html': 'text/html; charset=utf-8', '.mjs': 'text/javascript', '.wasm': 'application/wasm'};

async function launch(name) {
  const channel = name === 'chrome' || name === 'msedge' ? name : '';
  if (!channel && name !== 'chromium') return {browser:await playwright[name].launch({headless:true})};
  const selected = await chooseAdapter({chromium:playwright.chromium, channel});
  console.log(`${name} bridge checks use the ${selected.adapter} WebGPU adapter ${selected.name}`);
  const {launchOptions} = browserOptions(selected.adapter, channel);
  const browser = await playwright.chromium.launch({channel:channel || undefined, headless:true, ...launchOptions});
  return {browser, selected};
}

async function serve(extra) {
  const server = createServer(async (request, response) => {
    const path = decodeURIComponent(new URL(request.url, 'http://localhost').pathname);
    const file = modules.get(path) || normalize(join(root, path));
    const headers = {'content-security-policy': policy, 'cache-control': 'no-store', ...extra};
    if (!modules.has(path) && !file.startsWith(root)) return response.writeHead(403, headers).end();
    try {
      const body = await readFile(file);
      response.writeHead(200, {...headers, 'content-type': types[extname(file)] || 'application/octet-stream'}).end(body);
    } catch {
      response.writeHead(404, headers).end();
    }
  });
  await new Promise(listening => server.listen(0, '127.0.0.1', listening));
  return {server, url: `http://127.0.0.1:${server.address().port}/tests/js_bridge/page.html`};
}

const pages = [{label: '', ...await serve({})}, {label: ' (isolated)', ...await serve(isolation)}];
let failures = 0;
try {
  for (const name of names) {
    const {browser, selected} = await launch(name);
    try {
      for (const {label, url} of pages) {
        const page = await browser.newPage();
        const errors = [];
        page.on('pageerror', error => errors.push(String(error)));
        await page.goto(url);
        const handle = await page.waitForFunction(() => globalThis.bridgeResult, null, {timeout: 120000});
        const result = await handle.jsonValue();
        if (selected && result.ok) {
          // The ordinary page lacks SharedArrayBuffer by design. Both
          // Chromium pages must exercise WebGL2 and WebGPU on the chosen adapter.
          if (/; skipped:[^;]*\b(?:WebGL2|WebGPU)\b/.test(result.text)) errors.push('Missing graphics checks');
          const software = await page.evaluate(async () => (await navigator.gpu?.requestAdapter())?.info.isFallbackAdapter);
          if (software !== selected.software) errors.push('Expected the ' + selected.adapter + ' WebGPU adapter');
        }
        console.log(`${name} ${browser.version()}${label}: ${result.ok ? result.text : 'FAILED\n' + result.text}`);
        for (const error of errors) console.log(`${name}${label} page error: ${error}`);
        if (!result.ok || errors.length) ++failures;
        await page.close();
      }
    } finally {
      await browser.close();
    }
  }
} finally {
  for (const {server} of pages) server.close();
}
if (failures) {
  console.error(`Bridge checks failed in ${failures} page(s)`);
  process.exitCode = 1;
}
