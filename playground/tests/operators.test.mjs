import {test} from 'node:test';
import {fixtureSource, guestString, openTower, runSelectedTest} from './compiler_test_host.mjs';
import {engineSuite} from './engine_case_host.mjs';
import {moduleText} from './module_case_host.mjs';

const tower = await openTower();
const check = await engineSuite({subject:tower});
for (const fixture of ['operators', 'null_operators']) {
  test(fixture + ' preserve values, grouping and effects through Foundation', () => check(fixture));
  test(fixture + ' agree with LLVM/Wasm', {skip:!!process.env.TOWER_INTERPRETER_ONLY},
    () => check(fixture + '_llvm'));
}
test('every compound operator reuses its binary operation semantics', () => check('compound_operators'));

test('invalid operator operands are rejected before execution', async () => {
  // The outer test reads the result of a real request on a separate interpreter.
  let result;
  const helperPath = '.tower/tests/increment_builtin.tower';
  const helper = {path:helperPath, text:fixtureSource(helperPath)};
  const checks = await openTower({imports: {
    operator_execute(context, name) {
      const entry = '.tower/tests/' + guestString(context, name) + '.tower';
      const handle = tower.compileFiles([{path:entry, text:fixtureSource(entry)}, helper]);
      try {
        result = tower.execute(handle, 100000);
        return result.steps;
      } finally { tower.destroyExecution(handle); }
    },
    operator_text(context, field) {
      return moduleText(context, result[guestString(context, field)]);
    },
    operator_output_length() { return result.output.length; },
  }});
  runSelectedTest(checks, '.tower/tests/operator_inputs/rejections.tower');
});
