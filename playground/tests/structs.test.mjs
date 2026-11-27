import {test} from 'node:test';
import {copyText} from './guest_text.mjs';
import {observationJSON} from './browser_observations.mjs';
import {readFile} from 'node:fs/promises';
import {executeWasm} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openLLVM, openTower, runSelectedTest} from './compiler_test_host.mjs';
import {originalDiagnostic} from '../src/foundation-source.mjs';

const root = '.tower/tests/struct_cases/';
const milestone = '.tower/examples/structs.tower';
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

let observations;
const reflected = (context, name) => {
  const type = guestString(context, name);
  const item = observations.source.types.find(t => t.name === type);
  if (!item) throw new Error('Missing reflected type ' + type);
  return item;
};

// The assertion guest must never compile on the instance whose live nodes it measures.
const checks = await openTower({imports: {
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
}});

function check(name, observed = {}) {
  observations = observed;
  try { runSelectedTest(checks, root + 'browser/' + name + '_test.tower', 300, {suffix:'_browser_test.tower'}); }
  finally { observations = undefined; }
}

const cases = [
  ['milestone example', 'milestone', milestone],
  ['nested inline structs', 'nested'],
  ['recursive pointer fields', 'recursive'],
  ['forward types and functions', 'forward'],
  ['field destination captured before a call redirects its pointer', 'redirect'],
  ['pointer stored in a field aliases a scalar', 'scalar_alias'],
  ['field pointers before initialization', 'field_address'],
  ['empty structs still have distinct storage', 'empty'],
  ['quoted type and field names', 'quoted'],
];

for (const [name, file, path = root + file + '.tower'] of cases) {
  test(`structs round trip and execute: ${name}`, async t => {
    const output = await readFile(new URL(`../../scaffolding/tests/struct_cases/${file}.expected`, import.meta.url), 'utf8');
    const handle = tower.compile(fixtureSource(path));
    try {
      const source = tower.execute(handle, 10000);
      const formatted = tower.foundation(handle);
      const second = tower.compileFoundation(formatted.source);
      let roundtrip;
      try {
        const canonical = tower.foundation(second);
        roundtrip = {...tower.execute(second), foundation:canonical.source, types:canonical.types};
      } finally { tower.destroyExecution(second); }
      const observed = {
        source:{...source, foundation:formatted.source, types:formatted.types},
        roundtrip, expected:{output},
      };
      if (llvm) {
        observed.compiler = llvm.compile(formatted.source);
        if (observed.compiler.status === 'compiled') {
          observed.llvm = originalDiagnostic(await executeWasm(observed.compiler), formatted.spans, formatted.sourceMap);
        }
      } else {
        await t.test('LLVM/Wasm', {skip:llvmSkip}, () => {});
      }
      check('roundtrip', observed);
    } finally { tower.destroyExecution(handle); }
  });
}

test('type objects expose deterministic layout and fields from one registry', () => {
  withSource(root + 'layout.tower', handle => {
    check('layout', {source:{...tower.execute(handle), types:tower.foundation(handle).types}});
  });
});

test('invalid structs and field operations are checked before effects', () => check('diagnostics'));
test('struct/type nodes are released with successful and rejected programs', () => check('release'));
