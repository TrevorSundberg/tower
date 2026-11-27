import {test} from 'node:test';
import {observationImports} from './browser_observations.mjs';
import {executeSteps, foundationRoundtrip} from './language_engine_host.mjs';
import {readFile} from 'node:fs/promises';
import {fixtureSource, guestString, runLLVM, openLLVM, openTower, runStandaloneTest} from './compiler_test_host.mjs';

const tower = await openTower();
const source = fixtureSource('.tower/tests/defer_scopes.tower');
const expected = (await readFile(new URL('../../scaffolding/tests/defer_scopes.expected.txt', import.meta.url), 'utf8')).replaceAll('\r\n', '\n');
const fixture = name => fixtureSource(`.tower/tests/defer_cases/${name}.tower`);
// The checker reads results from a separate compiler instance.
let rows;
const probes = await openTower({threads: {capacity: 1}, imports: {
  ...observationImports(() => rows),
  defer_roundtrip(_context, pointerBytes, fast) {
    rows = foundationRoundtrip(tower, source, Number(pointerBytes), fast, fast, 11, 10000);
    rows[0].expected = expected;
  },
  defer_reject(context, path, fast) {
    const handle = tower.compile(fixture(guestString(context, path)));
    try { rows = [executeSteps(tower, handle, 11, 10000, fast)]; }
    finally { tower.destroyExecution(handle); }
  },
  defer_complete(context, path, cursor) {
    const result = tower.complete(fixture(guestString(context, path)), Number(cursor));
    rows = [result, ...(result.options ?? [])];
    return rows.length - 1;
  },
}});

// Each registered Node selector enters a real inline Tower test with its own capabilities.
function checkCase(name, observations = [], chunks = 1) {
  try {
    rows = observations;
    runStandaloneTest(probes, `.tower/compiler/semantic_defer_test/${name}_test.tower`, chunks);
  } finally { rows = undefined; }
}

test('defer preserves scope, exit order, return snapshots and captured bindings through Foundation', () => {
  // Compare the complete canonical texts produced by all four executions.
  checkCase('roundtrip', [], 200);
});
test('defer agrees with raw and optimized LLVM/Wasm', {skip: !!process.env.TOWER_INTERPRETER_ONLY}, async () => {
  const runs = [];
  const llvm = await openLLVM();
  for (const optimize of [false, true]) runs.push({...await runLLVM(llvm, source, {optimize}), expected});
  checkCase('llvm', runs);
});
test('defer rejects escaping cleanup control flow and unavailable lexical bindings', () => {
  checkCase('diagnostics');
});
test('traps stop execution without unwinding and deferred traps preserve definite termination', () => {
  checkCase('traps');
});
test('Foundation retains defer as an ordinary identifier', () => {
  const handle = tower.compile(fixture('foundation_identifier'));
  try {
    checkCase('identifier', [executeSteps(tower, handle, 11, 10000)]);
  } finally { tower.destroyExecution(handle); }
});
test('defer completion retains source bindings and cleanup control-flow scope', () => {
  checkCase('completion');
});
