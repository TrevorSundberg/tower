import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';

// What a build makes for these tests. The complete check names every file in a variable.
// Without the variable it is where the older scripts put it.
const root = new URL('../../', import.meta.url);
const made = (variable, path) => process.env[variable]
  ? pathToFileURL(resolve(process.env[variable]) + (path.endsWith('/') ? '/' : '')) : new URL(path, root);

export const towerWasm = made('TOWER_TEST_WASM', 'build/browser-wasi/tower.wasm');
export const threadsWasm = made('TOWER_TEST_THREADS_WASM', 'build/browser-wasi-threads/tower.wasm');
export const workWasm = made('TOWER_TEST_WORK_WASM', 'build/browser-wasi-threads/tower-work-tests.wasm');
export const llvmWasm = made('TOWER_TEST_LLVM_WASM', 'build/browser-wasi-llvm/tower-llvm.wasm');
export const crossWasm = made('TOWER_TEST_CROSS_WASM', 'build/browser-wasi-llvm/tower-cross.wasm');
export const dynamicRuntime = made('TOWER_TEST_DYNAMIC_RUNTIME', 'build/browser-wasi/dynamic-wasm32.a');
export const foreignArchive = made('TOWER_TEST_FOREIGN_ARCHIVE', 'build/linking/wasm-fixture.a');
export const nativeWasm = made('TOWER_TEST_NATIVE_WASM', 'build/linking/native-compiled.wasm');
// Folders: the editable compiler, and what tests write themselves.
export const compilerProject = made('TOWER_TEST_COMPILER_PROJECT', 'build/compiler-project/');
export const compilerWorkbench = made('TOWER_TEST_COMPILER_WORKBENCH', 'build/compiler-workbench/');
export const rokuDevice = made('TOWER_TEST_ROKU_DEVICE', 'build/roku-device/');
