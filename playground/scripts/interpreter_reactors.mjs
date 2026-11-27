// Explicit benchmark/profile selections are paths relative to the repository.
// A test override supplies the default image and resolves from the caller's cwd.
import {readFile} from 'node:fs/promises';
import {builtins, loadTowerBytes, loadLLVM} from '../tests/compiler-fixtures.mjs';

const root = new URL('../../', import.meta.url);
export async function openInterpreter(selection) {
  const path = selection ? new URL(selection, root) :
    process.env.TOWER_TEST_WASM ?? new URL('build/browser-wasi/tower.wasm', root);
  return loadTowerBytes(await readFile(path), undefined, builtins.foundation);
}

export async function openInterpreterLLVM() {
  const bytes = process.env.TOWER_TEST_LLVM_WASM ? undefined :
    await readFile(new URL('build/browser-wasi-llvm/tower-llvm.wasm', root));
  return loadLLVM(bytes, undefined, builtins.foundation);
}
