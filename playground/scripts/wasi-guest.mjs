// Shared by Node and the browser coordinator. Each invocation owns its
// filesystem, memory and (for a WASI threads reactor) worker group.
import {TowerWASI, WASIExit} from '../src/wasi-host.mjs';
import {compilerThreads} from '../src/compiler-threads.mjs';

export async function wasiGuest(module, input, capacity) {
  const wasi = new TowerWASI({log:line => console.error(line)});
  // Use a regular virtual file for binary stdout, bypassing the UTF-8 logger.
  wasi.fd(0).node.data = input;
  wasi.fds.set(1, {node:wasi.node(4), position:0});
  const threads = capacity ? await compilerThreads(module, {capacity}) : null;
  if (capacity && !threads) throw Error('Expected shared WASI memory');
  try {
    const instance = await WebAssembly.instantiate(module, {
      wasi_snapshot_preview1:wasi.wasiImport, env:threads?.env, wasi:threads?.wasi,
    });
    threads?.attach(instance);
    wasi.initialize(instance);
    try { instance.exports._start(); }
    catch (error) { if (threads || !(error instanceof WASIExit && error.code === 0)) throw error; }
    threads?.check();
    if (wasi.fd(0).position !== input.length) throw Error('Incomplete WASI input');
    return wasi.fd(1).node.data;
  } finally { threads?.close(); }
}

if (typeof self !== 'undefined' && typeof document === 'undefined') {
  self.onmessage = async ({data:{wasm, input, capacity}}) => {
    try { self.postMessage({bytes:await wasiGuest(await WebAssembly.compile(wasm), input, capacity)}); }
    catch (error) { self.postMessage({error:error.stack || error.message}); }
  };
}
