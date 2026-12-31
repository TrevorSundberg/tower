// WebAssembly transport only. Tower supplies program/stdin/stdout triples and
// checks the captured bytes. A fresh instance owns each guest's linear memory.
// Programs and stdout lie in the folder "wasi" or "browser", or have a full path.
import {readFile, writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {wasiGuest} from './wasi-guest.mjs';

const [host, ...files] = process.argv.slice(2);
if (!['wasi', 'browser'].includes(host) || !files.length)
  throw Error('Expected wasi or browser followed by program/input/output triples');

async function browserThreads({wasm, input, capacity}) {
  if (!crossOriginIsolated) throw Error('Shared Wasm requires cross-origin isolation');
  const {createCompilerWorker} = await import('/src/compiler-worker-group.mjs');
  const worker = createCompilerWorker('/scripts/wasi-guest.mjs', {type:'module', capacity});
  let timer;
  try {
    return await new Promise((resolve, reject) => {
      timer = setTimeout(() => reject(Error('WASI worker timeout')), 30000);
      worker.onerror = event => reject(Error(event.message));
      worker.onmessage = ({data}) => data.error ? reject(Error(data.error)) : resolve([...data.bytes]);
      worker.postMessage({wasm, input:Uint8Array.from(input), capacity});
    });
  } finally { clearTimeout(timer); worker.terminate(); }
}

async function browserGuest({wasm, input}) {
  const signatures = {platform_read:['u32','u8*','usize'], platform_write:['u32','u8*','usize']};
  const output = [];
  let offset = 0;
  const result = await guest.executeWasm({wasm, signatures}, undefined, {
    stdin(dest) {
      if (!dest.length || offset === input.length) return 0;
      dest[0] = input[offset++];
      return 1;
    },
    onBytes(data) { output.push(...data); },
  });
  if (result.status !== 'done' || result.outputTruncated || offset !== input.length)
    throw Error(result.error || 'Incomplete browser transfer');
  return output;
}

let browser, page;
try {
  if (host === 'browser') {
    const {chromium} = await import('@playwright/test');
    const {build} = await import('esbuild');
    const entry = fileURLToPath(new URL('../src/llvm-host.mjs', import.meta.url));
    const bundle = await build({entryPoints:[entry], bundle:true, tsconfigRaw:{}, write:false, globalName:'guest', format:'iife'});
    browser = await chromium.launch({executablePath:process.env.TOWER_BROWSER});
    page = await browser.newPage();
    page.on('console', line => { if (line.type() === 'error') console.error(line.text()); });
    // Only the shared-memory group needs an isolated document. Serve its
    // local module graph through Playwright without opening a listener.
    const headers = {'Cross-Origin-Opener-Policy':'same-origin', 'Cross-Origin-Embedder-Policy':'require-corp'};
    await page.context().route('**/*', route => {
      const {pathname} = new URL(route.request().url());
      if (pathname === '/') return route.fulfill({headers, contentType:'text/html', body:'<!doctype html>'});
      if (pathname !== '/scripts/wasi-guest.mjs' && !/^\/src\/[a-z-]+\.mjs$/.test(pathname)) return route.abort();
      return route.fulfill({headers, contentType:'text/javascript', path:fileURLToPath(new URL('..'+pathname, import.meta.url))});
    });
    await page.addScriptTag({content:bundle.outputFiles[0].text});
  }
  const modules = new Map();
  let capacity = 0;
  for (let i = 0; i < files.length; i += 3) {
    if (files[i] === '--threads') {
      if (page && !capacity) {
        await page.goto('https://tower.invalid/');
        modules.clear(); // Navigation released the portable program handles.
      }
      capacity = Number(files[i + 1]);
      if (!Number.isInteger(capacity) || capacity < 1 || capacity > 256) throw Error('Invalid worker capacity');
      i += 2;
    }
    if (i + 3 > files.length) throw Error('Incomplete program/input/output triple');
    const [program, input, name] = files.slice(i, i + 3);
    const output = resolve(host, name);
    if (!modules.has(program)) {
      const bytes = await readFile(resolve(host, program));
      // Keep each program in its host across inputs. Closing the page releases the handles.
      modules.set(program, page ? await page.evaluateHandle(data => Uint8Array.from(data), [...bytes])
        : await WebAssembly.compile(bytes));
    }
    const wasm = modules.get(program);
    try {
      const data = await readFile(input);
      const bytes = page ? Buffer.from(await page.evaluate(capacity ? browserThreads : browserGuest,
        {wasm, input:[...data], capacity}))
        : await wasiGuest(wasm, data, capacity);
      await writeFile(output, bytes, {flag:'wx'});
    } catch (error) {
      throw Error(`${host}/${program} failed on ${input}`, {cause:error});
    }
  }
} finally { await browser?.close(); }
