// Browser transport for language tests executed by real Tower and LLVM reactors.
import {after} from 'node:test';
import {readFile} from 'node:fs/promises';
import {builtins, executeWasm, files, loadLLVM, loadTower} from './compiler-fixtures.mjs';

export {requireStatus, runSelectedTest, runStandaloneTest} from './selected_test.mjs';

const read = path => readFile(new URL('../../' + path, import.meta.url));
const bytes = process.env.TOWER_TEST_WASM ? undefined : await read('build/browser-wasi/tower.wasm');
export async function openTower(options) {
  const host = await loadTower(bytes, undefined, builtins.foundation, undefined, undefined, options);
  after(() => host.close());
  return host;
}

export async function openLLVM() {
  const bytes = process.env.TOWER_TEST_LLVM_WASM ? undefined : await read('build/browser-wasi-llvm/tower-llvm.wasm');
  return loadLLVM(bytes, undefined, builtins.foundation);
}

export function compilationFields(compiled) {
  return {compilation:compiled?.status, compilerError:compiled?.error, compileTruncated:compiled?.outputTruncated ?? false};
}

export function wasmFields(compiled) {
  return {...compilationFields(compiled), hasWasm:compiled?.wasm instanceof Uint8Array && compiled.wasm.length > 0};
}

export async function runCompiledWasm(compiled, options) {
  const fields = wasmFields(compiled);
  const execution = fields.compilation === 'compiled' && fields.hasWasm && !fields.compileTruncated
    ? await executeWasm(compiled, undefined, options) : undefined;
  return {...execution, ...fields};
}

export async function runLLVM(llvm, source, options) {
  if (typeof source !== 'string') return;
  return runCompiledWasm(llvm.compile(source, options));
}

const sources = new Map(files.map(({path, text}) => [path, text]));
export function fixtureSource(path) {
  if (!sources.has(path)) throw new Error('Missing Tower fixture ' + path);
  return sources.get(path);
}

export {guestString} from './guest_text.mjs';
