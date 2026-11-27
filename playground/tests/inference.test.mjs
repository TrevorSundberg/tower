import {test} from 'node:test';
import {source, expected, portable, readInference, roundtrip, llvmRuns} from './inference_observations.mjs';
import {files, runToEnd} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openLLVM, openTower, runStandaloneTest} from './compiler_test_host.mjs';

const tower = await openTower();
const llvm = process.env.TOWER_INTERPRETER_ONLY ? null : await openLLVM();
const inputs = 'inference_inputs/';
function withProgram(text, width, read) {
  const handle = tower.compile(text, {pointerBytes:width});
  try { return read(handle); }
  finally { tower.destroyExecution(handle); }
}

// The selected assertion and the compiler it observes have independent Wasm memories.
let records, streams;
const checks = await openTower({threads:{capacity:1}, imports:{
  inference_has_llvm: () => Boolean(llvm),
  inference_select(context, name) { streams = records[guestString(context, name)]; },
  inference_read(context, name, dest, capacity) {
    const key = guestString(context, name);
    if (key.startsWith('invalid/')) streams[key] = fixtureSource('.tower/tests/' + inputs + key);
    return readInference(context, streams, key, dest, capacity);
  },
  inference_run_width(_context, width) {
    streams.direct = portable(tower, source(inputs + 'width'), Number(width));
  },
  inference_reject(context, marked, plain) {
    const result = withProgram(guestString(context, marked), 4, handle => tower.execute(handle, 100_000));
    Object.assign(streams, result);
    if (llvm) {
      const compiled = llvm.compile(guestString(context, plain));
      streams['LLVM status'] = compiled.status;
      streams['LLVM error'] = compiled.error;
    }
    return typeof result.steps === 'number' ? result.steps : NaN;
  },
}});

// Selection re-registers its project. Only the assertion reactor needs this small import set.
checks.configureModules({files:files.filter(({path}) => path.startsWith('.tower/compiler/semantic_types_test/') ||
  path.startsWith('.tower/library/') || path === '.tower/backend/text.tower')});

function check(suite, values) {
  records = streams = values;
  try { runStandaloneTest(checks, '.tower/compiler/semantic_types_test/' + suite + '_test.tower', 60); }
  finally { records = streams = undefined; }
}

async function compare(suite, ...names) {
  const values = {};
  for (const name of names) {
    const path = name === 'inference_bindings' ? name : inputs + name;
    const text = source(path), row = roundtrip(tower, text, 4);
    values[name] = {...row, expected:await expected(path)};
    if (llvm) Object.assign(values[name], await llvmRuns(llvm, text, row.direct.foundation));
  }
  check(suite, values);
}

test('initializer inference supports literals, calls, comparisons and raw locations', async () => {
  await compare('bindings', 'inference_bindings', 'locations');
});
test('typed operands constrain literal peers without silently widening typed values', () => compare('peers', 'peers'));
test('module inference follows forward dependencies without changing effect order or storage order', async () => {
  await compare('dependencies', 'dependencies', 'annotation');
});
test('inference works through replacements and preserves local lexical scope', async () => {
  await compare('replacements', 'replacements', 'scope');
});
test('inferred address and storage widths follow the selected target', async () => {
  check('width', {'32-bit expected':await expected(inputs + 'width_32'), '64-bit expected':await expected(inputs + 'width_64')});
});
test('unresolved inference, incompatible types and literal range errors prevent every effect', async () => {
  // Inspect the declarations without running their forward reads of uninitialized storage.
  const canonical = withProgram(source(inputs + 'chain'), 4, handle => tower.foundation(handle));
  check('diagnostics', {formatError:canonical.error ?? '', Foundation:canonical.source, expected:await expected(inputs + 'chain'),
    'aggregate_inferred_copy.tower':source('semantic_invalid/aggregate_inferred_copy')});
});
test('source formatting preserves inference while canonical output spells the checked types', async () => {
  const handle = tower.create(source(inputs + 'format'));
  try {
    const parse = runToEnd(tower, handle).end;
    const formatted = tower.format(handle);
    check('format', {...roundtrip(tower, formatted.source, 4), parse:parse.status,
      parseTruncated:parse.outputTruncated ?? false, formatError:formatted.error !== undefined,
      formatted:formatted.source, expected:await expected(inputs + 'format')});
  } finally { tower.destroy(handle); }
});
