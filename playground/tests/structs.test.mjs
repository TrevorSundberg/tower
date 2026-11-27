import {test} from 'node:test';
import {copyText} from './guest_text.mjs';
import {observationJSON, openObservations} from './browser_observations.mjs';
import {readFileSync} from 'node:fs';
import {executeWasm} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openLLVM, openTower} from './compiler_test_host.mjs';
import {originalDiagnostic} from '../src/foundation-source.mjs';

const root = '.tower/tests/struct_cases/';
const goldens = new URL('../../scaffolding/tests/struct_cases/', import.meta.url);
const tower = await openTower();
let llvm, llvmSkip;
try { llvm = await openLLVM(); }
catch (error) {
  if (error.code !== 'ENOENT' || process.env.TOWER_TEST_LLVM_WASM) throw error;
  llvmSkip = error.message;
}

function withSource(path, observe) {
  const handle = tower.compile(fixtureSource(path));
  try { return observe(handle); }
  finally { tower.destroyExecution(handle); }
}

const cases = [];
let observations, sourceHandle, formatted;
const reflected = (context, name) => {
  const type = guestString(context, name);
  const item = observations.source.types.find(t => t.name === type);
  if (!item) throw new Error('Missing reflected type ' + type);
  return item;
};

// The assertion guest must never compile on the instance whose live nodes it measures.
const observe = await openObservations({
  struct_result(context, engine, property) {
    const row = observations[guestString(context, engine)], key = guestString(context, property);
    if (!Object.hasOwn(row, key)) throw new Error('Missing struct result ' + key);
    return copyText(context, observationJSON(row[key]) ?? 'undefined');
  },
  struct_text: (context, engine, key) => copyText(context, observations[guestString(context, engine)][guestString(context, key)]),
  struct_has_llvm: () => !!llvm,
  struct_type_size: (context, name) => reflected(context, name).size,
  struct_alignment: (context, name) => reflected(context, name).alignment,
  struct_field_count: (context, name) => reflected(context, name).fields.length,
  struct_field_offset: (context, name, index) => reflected(context, name).fields[index].offset,
  struct_field(context, owner, index) {
    const field = reflected(context, owner).fields[index];
    return copyText(context, observationJSON(field));
  },
  struct_execute_invalid(context, file) {
    observations.source = withSource(root + 'invalid/' + guestString(context, file) + '.tower', h => tower.execute(h));
  },
  struct_steps: () => observations.source.steps,
  struct_output_size: () => observations.source.output.length,
  struct_live_nodes: () => tower.exports.tw_live_nodes(),
  struct_compile_execute_inspect_release(context, path) {
    return withSource(guestString(context, path), handle => {
      observations.source = tower.execute(handle);
      tower.foundation(handle);
      return tower.exports.tw_live_nodes();
    });
  },
  struct_register(context, name, path, golden) {
    cases.push({name:guestString(context, name), path:guestString(context, path), golden:guestString(context, golden)});
  },
  struct_selected_path: context => copyText(context, observations.path),
  struct_read_golden() {
    observations.expected = {output:readFileSync(new URL(observations.golden, goldens), 'utf8')};
  },
  struct_inspect_source(context, path, budget) {
    sourceHandle = tower.compile(fixtureSource(guestString(context, path)));
    const result = tower.execute(sourceHandle, budget);
    formatted = tower.foundation(sourceHandle);
    observations.source = {...result, foundation:formatted.source, types:formatted.types};
  },
  struct_reparse() {
    const second = tower.compileFoundation(formatted.source);
    try {
      const canonical = tower.foundation(second);
      observations.roundtrip = {...tower.execute(second), foundation:canonical.source, types:canonical.types};
    } finally { tower.destroyExecution(second); }
  },
  struct_compile_llvm() { observations.compiler = llvm.compile(formatted.source); },
}, {
  async struct_run_llvm() {
    observations.llvm = originalDiagnostic(await executeWasm(observations.compiler), formatted.spans, formatted.sourceMap);
    return [];
  },
  async struct_skip_llvm() {
    await observations.context.test('LLVM/Wasm', {skip:llvmSkip}, () => {});
    return [];
  },
});

async function check(name, selected = {}) {
  observations = selected;
  try { await observe('tests/struct_cases/browser/' + name); }
  finally {
    if (sourceHandle !== undefined) tower.destroyExecution(sourceHandle);
    observations = sourceHandle = formatted = undefined;
  }
}

await check('inventory');
for (const row of cases) {
  test(`structs round trip and execute: ${row.name}`, context => check('roundtrip', {...row, context}));
}

test('type objects expose deterministic layout and fields from one registry', () => check('layout'));
test('invalid structs and field operations are checked before effects', () => check('diagnostics'));
test('struct/type nodes are released with successful and rejected programs', () => check('release'));
