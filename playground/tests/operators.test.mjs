import {test} from 'node:test';
import {executeSteps, foundationRoundtrip} from './language_engine_host.mjs';
import {observationImports, openObservations} from './browser_observations.mjs';
import {readFile} from 'node:fs/promises';
import {fixtureSource, guestString, runLLVM, openLLVM, openTower, runSelectedTest} from './compiler_test_host.mjs';
const traces = await Promise.all(['operators', 'null_operators'].map(async fixture => {
  const path = new URL('../../scaffolding/tests/' + fixture + '.expected', import.meta.url);
  const expected = (await readFile(path, 'utf8')).replaceAll('\r\n', '\n');
  return {fixture, expected, source:fixtureSource('.tower/tests/' + fixture + '.tower')};
}));
const tower = await openTower();
const check = await openObservations();
for (const {fixture, source, expected} of traces) {
  test(fixture + ' preserve values, grouping and effects through Foundation', () => {
    const rows = [];
    for (const pointerBytes of [4,8]) for (const fast of [false,true]) {
      const [direct, replay] = foundationRoundtrip(tower, source, pointerBytes, fast, false, 7, 100000);
      rows.push({...direct, pointerBytes, fast, expected}, replay);
    }
    check('tests/operator_inputs/trace', rows);
  });
  test(fixture + ' agree with LLVM/Wasm', {skip: !!process.env.TOWER_INTERPRETER_ONLY}, async () => {
    check('tests/operator_inputs/llvm', [{expected, ...await runLLVM(await openLLVM(), source)}]);
  });
}

test('every compound operator reuses its binary operation semantics', () => {
  tower.configureModules({entry:'.tower/tests/compound_operators.tower'});
  const handle = tower.compileTests();
  try {
    check('tests/operator_inputs/compound_suite', [{...executeSteps(tower, handle, 7, 100000), tests:tower.testCount(handle)}]);
  } finally { tower.destroyExecution(handle); }
});

test('invalid operator operands are rejected before execution', async () => {
  // The outer test reads the result of a real request on a separate interpreter.
  let result;
  const helperPath = '.tower/tests/increment_builtin.tower';
  const helper = {path:helperPath, text:fixtureSource(helperPath)};
  const checks = await openTower({imports: {
    ...observationImports(() => [result]),
    operator_execute(context, name) {
      const entry = '.tower/tests/' + guestString(context, name) + '.tower';
      const handle = tower.compileFiles([{path:entry, text:fixtureSource(entry)}, helper]);
      try {
        result = tower.execute(handle, 100000);
        return result.steps;
      } finally { tower.destroyExecution(handle); }
    },
  }});
  runSelectedTest(checks, '.tower/tests/operator_inputs/rejections.tower');
});
