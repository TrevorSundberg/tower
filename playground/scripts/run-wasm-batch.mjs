// WebAssembly transport only. Tower supplies program/stdin/stdout triples and
// checks the captured bytes. A fresh instance owns each guest's linear memory.
import {readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';
import {TowerWASI, WASIExit} from '../src/wasi-host.mjs';

const [host, ...files] = process.argv.slice(2);
if (!['wasi', 'browser'].includes(host) || !files.length || files.length % 3)
  throw Error('Expected wasi or browser followed by program/input/output triples');

async function wasiGuest(module, input) {
  const wasi = new TowerWASI({log:line => console.error(line)});
  // Use a regular virtual file for binary stdout, bypassing the UTF-8 logger.
  wasi.fd(0).node.data = input;
  wasi.fds.set(1, {node:wasi.node(4), position:0});
  const instance = await WebAssembly.instantiate(module, {wasi_snapshot_preview1:wasi.wasiImport});
  wasi.initialize(instance);
  try { instance.exports._start(); }
  catch (error) { if (!(error instanceof WASIExit && error.code === 0)) throw error; }
  if (wasi.fd(0).position !== input.length) throw Error('Incomplete WASI input');
  return wasi.fd(1).node.data;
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
    const bundle = await build({entryPoints:[entry], bundle:true, write:false, globalName:'guest', format:'iife'});
    browser = await chromium.launch();
    page = await browser.newPage();
    await page.addScriptTag({content:bundle.outputFiles[0].text});
  }
  const modules = new Map();
  for (let i = 0; i < files.length; i += 3) {
    const [program, input, name] = files.slice(i, i + 3);
    const output = join(host, name);
    if (!modules.has(program)) {
      const bytes = await readFile(join(host, program));
      // Keep each program in its host across inputs. Closing the page releases the handles.
      modules.set(program, page ? await page.evaluateHandle(data => Uint8Array.from(data), [...bytes])
        : await WebAssembly.compile(bytes));
    }
    const wasm = modules.get(program);
    try {
      const data = await readFile(input);
      const bytes = page ? Buffer.from(await page.evaluate(browserGuest, {wasm, input:[...data]}))
        : await wasiGuest(wasm, data);
      await writeFile(output, bytes, {flag:'wx'});
    } catch (error) {
      throw Error(`${host}/${program} failed on ${input}`, {cause:error});
    }
  }
} finally { await browser?.close(); }
