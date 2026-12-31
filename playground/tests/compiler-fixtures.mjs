import {backendTextModules, fixtureModules, testDataModules} from './backend_text_modules.mjs';
// Existing host tests supply explicit source capabilities to the Tower loader.
// These wrappers only transport files; imports are parsed/resolved by Tower.
import {readFile} from 'node:fs/promises';
import {readFileSync, readdirSync} from 'node:fs';
import {loadTower as createTower} from '../src/tower-host.mjs';
import {loadLLVM as createLLVM} from '../src/llvm-host.mjs';
export {runToEnd} from '../src/tower-host.mjs';
export {executeWasm} from '../src/llvm-host.mjs';
const root = new URL('../../scaffolding/', import.meta.url);
export const builtins = Object.fromEntries(await Promise.all(['bedrock','foundation','tower'].map(async name =>
  [name, await readFile(new URL(name + '.tower', root), 'utf8')])));
// A module, or every module in a folder: "tests/defer_cases/". The empty name is the whole tree.
function sources(name) {
  if (name === '' || name.endsWith('/')) return readdirSync(new URL(name, root), {withFileTypes:true})
    .flatMap(entry => sources(name + entry.name + (entry.isDirectory() ? '/' : '')));
  return name.endsWith('.tower') ? [{path:'.tower/' + name, text:readFileSync(new URL(name, root), 'utf8')}] : [];
}
// The complete check lists what each test may use, so a change elsewhere doesn't repeat it.
export const files = (process.env.TOWER_TEST_SOURCES?.split(' ').filter(Boolean) ?? ['']).flatMap(sources);
export const backendTextPaths = backendTextModules.map(name => `.tower/${name}.tower`);
export const fixtureLibraryPaths = fixtureModules.map(name => `.tower/${name}.tower`);
export const testDataPaths = testDataModules.map(name => `.tower/${name}.tower`);
export const backendTestPaths = new Set([...backendTextPaths, ...fixtureLibraryPaths]);
Object.assign(builtins, Object.fromEntries(files.filter(file => /^\.tower\/(?:[^/]+|types\/[^/]+)\.tower$/.test(file.path)).map(file => [file.path.slice('.tower/'.length, -'.tower'.length), file.text])));
export async function loadTower(bytes, log, bootstrap, foundation, bedrock = builtins.bedrock, options = {}) {
  if (process.env.TOWER_TEST_WASM) bytes = await readFile(process.env.TOWER_TEST_WASM);
  return loadTowerBytes(bytes, log, bootstrap, foundation, bedrock, options);
}
export async function loadTowerBytes(bytes, log, bootstrap, foundation, bedrock = builtins.bedrock, options = {}) {
  const host = await createTower(bytes, log, bootstrap, foundation, bedrock, {tower:builtins.tower, builtins, ...options});
  host.configureModules({files});
  return host;
}
export async function loadLLVM(bytes, log, bootstrap, foundation, bedrock = builtins.bedrock, options = {}) {
  if (process.env.TOWER_TEST_LLVM_WASM) bytes = await readFile(process.env.TOWER_TEST_LLVM_WASM);
  const host = await createLLVM(bytes, log, bootstrap, foundation, bedrock, {tower:builtins.tower, builtins, ...options});
  host.configureModules({files});
  return host;
}

export {generatedSource} from './generated_source.mjs';
