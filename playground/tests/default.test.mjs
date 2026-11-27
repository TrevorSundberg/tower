import {test} from 'node:test';
import {readFile} from 'node:fs/promises';
import {fixtureSource, openTower, openLLVM} from './compiler_test_host.mjs';
import {openObservations} from './browser_observations.mjs';
import {engineRows, executeGuest, formatGuest} from './language_engine_host.mjs';

const tower = await openTower();
const llvm = process.env.TOWER_INTERPRETER_ONLY ? null : await openLLVM();
const check = await openObservations();
const inputs = 'tests/default_inputs/';
const source = name => fixtureSource('.tower/' + inputs + name + '.tower');
async function compareFile(stem, entry = 'engines') {
  const wanted = (await readFile(new URL('../../scaffolding/' + stem + '.expected.txt', import.meta.url), 'utf8')).replaceAll('\r\n', '\n');
  const rows = await engineRows(tower, llvm, fixtureSource('.tower/' + stem + '.tower'));
  rows[0].expected = wanted;
  check(inputs + 'browser/' + entry, rows);
}

test('default uses exact contextual and explicit scalar types', async () => {
 await compareFile(inputs + 'scalars');
});
test('aggregate defaults initialize complete target storage including padding and nested arrays', async () => {
 await compareFile(inputs + 'aggregate', 'aggregate');
});
test('reset evaluates a destination once and preserves surrounding effects and deferred cleanup', async () => {
 await compareFile(inputs + 'reset');
});
test('generic inference and ordinary compile-time execution share default semantics', async () => {
 await compareFile(inputs + 'generics');
});
test('default values support ordinary struct copies and staged scalar results', async () => {
 await compareFile('tests/default_struct_values');
});
test('default diagnoses missing types and incompatible conversions', () => {
  const names = ['missing_type', 'void_type', 'scalar_mismatch', 'nominal_mismatch', 'print_aggregate',
    'consumed_reset', 'missing_argument_type', 'compound_reset'];
  check(inputs + 'browser/diagnostics', names.map(name => ({name, ...executeGuest(tower, source('invalid/' + name))})));
});
test('formatting preserves default syntax and Foundation keeps its ordinary identifier', () => {
  const first = formatGuest(tower, source('format'));
  const next = formatGuest(tower, first.formatted.source);
  check(inputs + 'browser/format', [{status:first.status, formatted:first.formatted.source, error:first.formatted.error !== undefined,
    replay:next.status, reparsed:next.formatted.source, output:executeGuest(tower, first.formatted.source).output,
    identifier:executeGuest(tower, source('identifier')).output}]);
});
