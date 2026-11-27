import {test} from 'node:test';
import {openObservations} from './browser_observations.mjs';
import {copyText} from './guest_text.mjs';
import {readFile} from 'node:fs/promises';
import {fixtureSource, guestString, llvmOutput, openLLVM, openTower, runSelectedTest} from './compiler_test_host.mjs';
const traces = await Promise.all(['operators', 'null_operators'].map(async fixture => {
  const path = new URL('../../scaffolding/tests/' + fixture + '.expected', import.meta.url);
  const expected = (await readFile(path, 'utf8')).replaceAll('\r\n', '\n');
  return {fixture, expected, source:fixtureSource('.tower/tests/' + fixture + '.tower')};
}));
const tower = await openTower();
const check = await openObservations();
function execute(handle) {
  let output = '', result;
  for (let i = 0; i < 100000; ++i) {
    result = tower.execute(handle, 7); output += result.output;
    if (result.status !== 'executing') break;
  }
  return {...result, output};
}
for (const {fixture, source, expected} of traces) {
  test(fixture + ' preserve values, grouping and effects through Foundation', () => {
    const rows = [];
    for (const pointerBytes of [4,8]) for (const fast of [false,true]) {
      const handle = tower.compile(source, {pointerBytes});
      try {
        if (fast) tower.useFast(handle);
        const result = execute(handle);
        const canonical = tower.foundation(handle).source;
        const rebuilt = tower.compileFoundation(canonical);
        try {
          const replay = execute(rebuilt);
          rows.push({...result, pointerBytes, fast, expected, canonical, 'replay status':replay.status,
            'replay output':replay.output, reparsed:tower.foundation(rebuilt).source});
        } finally { tower.destroyExecution(rebuilt); }
      } finally { tower.destroyExecution(handle); }
    }
    check('tests/operator_inputs/trace', rows);
  });
  test(fixture + ' agree with LLVM/Wasm', {skip: !!process.env.TOWER_INTERPRETER_ONLY}, async () => {
    check('tests/operator_inputs/llvm', [{expected, output:await llvmOutput(await openLLVM(), source)}]);
  });
}

test('every compound operator reuses its binary operation semantics', () => {
  tower.configureModules({entry:'.tower/tests/compound_operators.tower'});
  const handle = tower.compileTests();
  try {
    check('tests/operator_inputs/compound_suite', [{...execute(handle), tests:tower.testCount(handle)}]);
  } finally { tower.destroyExecution(handle); }
});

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
      return copyText(context, result[guestString(context, field)] ?? '');
    },
    operator_output_length() { return result.output.length; },
  }});
  runSelectedTest(checks, '.tower/tests/operator_inputs/rejections.tower');
});
