import {readFileSync} from 'node:fs';
import {after} from 'node:test';
import {loadTower} from '../src/tower-host.mjs';
import {copyText} from './guest_text.mjs';
import {caseRoster, selectedTestSteps} from './selected_test.mjs';

// The Tower API uses NUL-terminated UTF-8. Reject embedded terminators so an
// unexpected suffix in host output cannot disappear before an equality check.
export function moduleText(context, text) {
  if (typeof text !== 'string' || text.includes('\0')) throw new Error('Expected NUL-free module text');
  return copyText(context, text);
}

// A missing flag must survive the integer-valued guest call.
export function truncationFlag(result) {
  return typeof result.outputTruncated === 'boolean' ? Number(result.outputTruncated) : -1;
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

export async function registerBrowserCases(source, run) {
  const roster = caseRoster(source);
  const host = await moduleHost({imports:roster.imports, threads:{capacity:1}});
  try { roster.register(host, 'cases', run); }
  finally { host.close(); }
}

// Keep the assertion VM separate from the project whose loader is under test.
function moduleCaseHost(directory, imports, settle, support = 'session.tower') {
  const root = new URL(directory + '/', import.meta.url);
  const prefix = 'playground/tests/' + directory + '/';
  const libraries = Object.fromEntries(['library/testing', 'backend/text', 'library/vector']
    .map(name => [name, read(sources, name + '.tower')]));
  let checks;
  after(() => checks?.close());
  async function open() {
    checks ??= await moduleHost({imports, builtins:{...grammar, ...libraries}, threads:{capacity:1}});
    return checks;
  }
  async function run(name, chunks = 10, suffix = '_module_test.tower') {
    await open();
    const entry = name + '_test.tower';
    const files = [entry, support].map(path => ({path:prefix + path, text:read(root, path)}));
    // Each entry belongs to a named Node registration. Collect its explicit
    // test body directly, without requiring a same-stem Tower production file.
    const steps = selectedTestSteps(checks, prefix + entry, chunks, {files, suffix}, settle ? 8192 : undefined);
    for (const _ of steps) { if (settle) await settle(); }
  }
  return {open, run};
}

export function selectedCases(...args) {
  return moduleCaseHost(...args).run;
}

export async function registerModuleCases(directory, imports, {settle, cleanup}) {
  const roster = caseRoster(directory + '/browser_cases.tower');
  const checks = moduleCaseHost(directory, {...imports, ...roster.imports}, settle);
  roster.register(await checks.open(), 'cases', async (entry, chunks, suffix) => {
    try { await checks.run(entry, chunks, suffix); }
    finally { await cleanup(); }
  });
}
