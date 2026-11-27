import {test} from 'node:test';
import {observationSuite} from './node_observations.mjs';
import {readFile} from 'node:fs/promises';
import {executeWasm} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openLLVM, openTower} from './compiler_test_host.mjs';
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

let types, reflected;
const check = observationSuite(observe => ({
  struct_has_llvm:() => !!llvm,
  struct_reflect(ctx, name) {
    const key = guestString(ctx, name);
    reflected = types.find(type => type.name === key);
    if (reflected) observe(reflected);
    return reflected !== undefined;
  },
  struct_field(_ctx, index) {
    const field = reflected.fields[index];
    observe(field);
    return Object.keys(field).length;
  },
  struct_execute_invalid(ctx, file) {
    observe(withSource(root + 'invalid/' + guestString(ctx, file) + '.tower', h => tower.execute(h)));
  },
  struct_live_nodes:() => tower.exports.tw_live_nodes(),
  struct_compile_execute_inspect_release(ctx, path) {
    return withSource(guestString(ctx, path), handle => {
      observe(tower.execute(handle));
      tower.foundation(handle);
      return tower.exports.tw_live_nodes();
    });
  },
}));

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
        roundtrip = {...tower.execute(second), foundation:canonical.source, registry:JSON.stringify(canonical.types)};
      } finally { tower.destroyExecution(second); }
      const observed = {
        source:{...source, foundation:formatted.source, registry:JSON.stringify(formatted.types)},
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
      await check('struct_roundtrip', observed);
    } finally { tower.destroyExecution(handle); }
  });
}

test('type objects expose deterministic layout and fields from one registry', async () => {
  const source = withSource(root + 'layout.tower', handle => {
    const result = tower.execute(handle);
    types = tower.foundation(handle).types;
    return result;
  });
  try { await check('struct_layout', source); }
  finally { types = reflected = undefined; }
});

test('invalid structs and field operations are checked before effects', () => check('struct_diagnostics'));
test('struct/type nodes are released with successful and rejected programs', () => check('struct_release'));
