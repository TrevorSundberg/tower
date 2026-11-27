import {test} from 'node:test';
import {source, expected, portable, readInference, roundtrip, llvmRuns} from './inference_observations.mjs';
import {files, runToEnd} from './compiler-fixtures.mjs';
import {guestString, openLLVM, openTower, runStandaloneTest} from './compiler_test_host.mjs';

const tower = await openTower();
const llvm = process.env.TOWER_INTERPRETER_ONLY ? null : await openLLVM();
const cases = '.tower/compiler/semantic_call_inference_cases/';
const inputs = 'generic_call_inputs/';
// The selected Tower test reads counted observations from a separate compiler instance.
let records, current;
const checks = await openTower({threads:{capacity:1}, imports:{
  inference_has_llvm: () => Boolean(llvm),
  inference_select(context, name) { current = records[guestString(context, name)]; },
  inference_read(context, name, dest, capacity) {
    const key = guestString(context, name);
    return readInference(context, current, key, dest, capacity);
  },
  deduction_execute(context, name) {
    current = portable(tower, source(inputs + guestString(context, name)), 4, false);
    return typeof current.errorOffset === 'number' ? current.errorOffset : NaN;
  },
}});
checks.configureModules({files:files.filter(({path}) => path.startsWith(cases) ||
  path === '.tower/compiler/semantic_types_test/observations.tower' ||
  path.startsWith('.tower/library/') || path === '.tower/backend/text.tower')});

function check(name, observations) {
  records = current = observations;
  try { runStandaloneTest(checks, cases + name + '_test.tower', 300); }
  finally { records = current = undefined; }
}

async function compare(path, text = source(path)) {
  const wanted = await expected(path);
  const records = {};
  let canonical;
  for (const width of [4, 8]) for (const fast of [false, true]) {
    const row = roundtrip(tower, text, width, fast);
    canonical = row.direct.foundation;
    records[(fast ? 'fast' : 'graph') + width * 8] = {...row, expected:wanted};
  }
  if (llvm) {
    const outputs = await llvmRuns(llvm, text, canonical);
    for (const record of Object.values(records)) Object.assign(record, outputs);
  }
  check('engines', records);
}

test('generic calls infer collection element types and reuse explicit specializations', async () => {
  await compare('generic_stack_module');
  await compare(inputs + 'collections');
});
test('typed peers constrain literals in either position without narrowing signed minima or u64', () =>
  compare(inputs + 'typed_peers'));
test('deduction preserves argument effect order and exact pointer/array nominal constraints', () =>
  compare(inputs + 'argument_order'));
test('nested specializations and straight-return aliases preserve nominal type identity', async () => {
  await compare('generic_pointer_alias', 'import tests.generic_pointer_alias;');
  await compare(inputs + 'nested_aliases');
});
test('unresolved or conflicting deductions diagnose and explicit calls remain supported', async () => {
  check('diagnostics', {explicit:{expected:await expected(inputs + 'explicit_call')}});
});
test('inferred calls retain deterministic specializations and typed completion', async () => {
  const text = source(inputs + 'identity');
  const direct = portable(tower, text, 4, false), second = portable(tower, text, 4, false);
  const edit = source(inputs + 'completion');
  const completion = tower.complete(edit, Buffer.byteLength(edit.slice(0, edit.lastIndexOf(')'))));
  const handle = tower.create(text);
  try {
    const parse = runToEnd(tower, handle).end;
    const formatted = tower.format(handle);
    check('specialization', {expected:await expected(inputs + 'identity'), direct, second,
      parse:parse.status, parseTruncated:parse.outputTruncated ?? false,
      formatted:formatted.source, formatError:formatted.error !== undefined,
      completionError:completion.error !== undefined,
      'completion labels':completion.options?.map(option => '\n' + option.label + '\n').join('')});
  } finally { tower.destroy(handle); }
});
test('the shared inferred worker fixture preserves its scalar kernel behavior', () => compare(inputs + 'worker'));
