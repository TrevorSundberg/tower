import {test} from 'node:test';
import {executeWasm} from './compiler-fixtures.mjs';
import {fixtureSource, openLLVM, openTower} from './compiler_test_host.mjs';
import {openObservations} from './browser_observations.mjs';

const tower = await openTower();
const llvm = process.env.TOWER_INTERPRETER_ONLY ? null : await openLLVM();
const check = await openObservations();
const root = 'tests/increment/';
const fixture = name => fixtureSource('.tower/' + root + name + '.tower');

async function compare(name, source) {
  const handle = tower.compile(source);
  try {
    let output = '', result;
    for (let i = 0; i < 20000; i++) {
      result = tower.execute(handle, 1);
      output += result.output;
      if (result.status !== 'executing') break;
    }
    const canonical = tower.foundation(handle).source;
    const replay = tower.compileFoundation(canonical);
    let reparsed;
    try { reparsed = tower.foundation(replay).source; }
    finally { tower.destroyExecution(replay); }
    const rows = [{...result, output, canonical, reparsed, hasLLVM:!!llvm}];
    if (llvm) {
      const compiled = llvm.compile(canonical);
      if (compiled.status !== 'compiled') throw new Error(compiled.error);
      rows.push({...await executeWasm(compiled), compiled:compiled.status});
    }
    check(root + 'browser/' + name, rows);
  } finally { tower.destroyExecution(handle); }
}

test('increment example uses ordinary places and standalone calls', () =>
  compare('example', fixtureSource('.tower/examples/increment.tower')));

test('the same increment rules compose in operands, calls, returns, conditions and indices', () =>
  compare('composition', fixture('composition')));

test('nested operands preserve left-to-right values and capture the assignment target first', () =>
  compare('nested', fixture('nested')));

test('address operands share checking and lowering for user and builtin calls', () =>
  compare('address', fixture('address')));

test('increment and nested calls retain static errors before execution', () => {
  const helper = {path:'tests/increment_builtin.tower', text:fixtureSource('.tower/tests/increment_builtin.tower')};
  const names = ['bool_operand', 'argument_type', 'void_value', 'missing_local', 'literal_place', 'nesting_limit'];
  const rows = names.map(name => {
    const handle = tower.compileFiles([{path:root + name + '.tower', text:fixture(name)}, helper]);
    try { return {...tower.execute(handle), name}; }
    finally { tower.destroyExecution(handle); }
  });
  check(root + 'browser/diagnostics', rows);
});

test('an infinite nested call stays resumable with one-step budgets', () => {
  const handle = tower.compile(fixture('forever'));
  try { check(root + 'browser/budget', Array.from({length:20}, () => tower.execute(handle, 1))); }
  finally { tower.destroyExecution(handle); }
});
