import {backendTextModules} from './backend_text_modules.mjs';
import {readFileSync} from 'node:fs';
import {after} from 'node:test';
import {loadTower} from '../src/tower-host.mjs';
import {copyText} from './guest_text.mjs';
import {selectedTestSteps} from './selected_test.mjs';

// The Tower API uses NUL-terminated UTF-8. Reject embedded terminators so an
// unexpected suffix in host output cannot disappear before an equality check.
export function moduleText(context, text) {
  if (typeof text !== 'string' || text.includes('\0')) throw new Error('Expected NUL-free module text');
  return copyText(context, text);
}

const sources = new URL('../../scaffolding/', import.meta.url);
const read = (root, name) => readFileSync(new URL(name, root), 'utf8');
const names = ['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower'];
const grammar = Object.fromEntries(names.map(name => [name, read(sources, name + '.tower')]));
let module;
export async function moduleHost(options = {}, wrapper = grammar.foundation) {
  module ??= WebAssembly.compile(readFileSync(process.env.TOWER_TEST_WASM ||
    new URL('../../build/browser-wasi/tower.wasm', import.meta.url)));
  return loadTower(await module, undefined, wrapper, undefined, grammar.bedrock,
    {builtins:grammar, tower:grammar.tower, ...options});
}

// Bedrock sessions derive a module's grammar from its imports. Bind the
// environment with an empty wrapper, then expose the ordinary Foundation file.
export async function bedrockModuleHost(options) {
  const host = await moduleHost(options, '');
  try {
    host.configureModules({builtins:{foundation:grammar.foundation}});
    return host;
  } catch (error) { host.close(); throw error; }
}

// Keep the assertion VM separate from the project whose loader is under test.
export function selectedCases(directory, imports, settle, support = 'session.tower') {
  const root = new URL(directory + '/', import.meta.url);
  const prefix = 'playground/tests/' + directory + '/';
  const libraries = Object.fromEntries(['library/testing', ...backendTextModules]
    .map(name => [name, read(sources, name + '.tower')]));
  let checks;
  after(() => checks?.close());
  return async (name, chunks = 10) => {
    checks ??= await moduleHost({imports, builtins:{...grammar, ...libraries}, threads:{capacity:1}});
    const entry = name + '_test.tower';
    const files = [entry, support].map(path => ({path:prefix + path, text:read(root, path)}));
    // Each entry belongs to a named Node registration. Collect its explicit
    // test body directly, without requiring a same-stem Tower production file.
    const steps = selectedTestSteps(checks, prefix + entry, chunks, {files, suffix:'_module_test.tower'}, settle ? 8192 : undefined);
    for (const _ of steps) { if (settle) await settle(); }
  };
}
