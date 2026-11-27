import {test} from 'node:test';
import {fixtureSource, openTower, openLLVM} from './compiler_test_host.mjs';
import {openObservations} from './browser_observations.mjs';
import {engineRows, executeGuest, formatGuest} from './language_engine_host.mjs';

const tower = await openTower();
const llvm = process.env.TOWER_INTERPRETER_ONLY ? null : await openLLVM();
const check = await openObservations();
const root = 'tests/foreach_inputs/';
const fixture = name => fixtureSource('.tower/' + root + name + '.tower');
const directory = {entry:'.tower/' + root + 'input.tower'};
tower.configureModules(directory);
llvm?.configureModules(directory);

async function compare(name) {
  check(root + 'browser/' + name, await engineRows(tower, llvm, fixture(name)));
}

test('foreach copies scalar values, borrows aggregates and evaluates its source once',
  () => compare('vector_values'));
test('foreach preserves ring FIFO order and aliases inherit nominal iteration',
  () => compare('ring_order'));
test('nominal protocols in one module clean up exactly once on break return and nesting',
  () => compare('protocol_cleanup'));
test('foreach inside for and deferred blocks keeps continue targets and cleanup order',
  () => compare('loop_targets'));

test('foreach diagnoses unsupported sources invalid protocols and escaping names', () => {
  const names = ['scalar_source', 'missing_protocol', 'aggregate_copy', 'escaped_item', 'mismatched_state',
    'scalar_element', 'void_element', 'missing_return'];
  check(root + 'browser/diagnostics', names.map(name => ({name, ...executeGuest(tower, fixture(name))})));
});

test('foreach formatting is stable and Foundation retains ordinary identifiers', () => {
  const first = formatGuest(tower, fixture('format_borrow'));
  const next = formatGuest(tower, first.formatted.source);
  check(root + 'browser/format', [first, next].map((result, index) => {
    const guest = executeGuest(tower, index ? fixture('foundation_identifier') : first.formatted.source);
    return {status:result.status, formatError:result.formatted.error !== undefined, formatted:result.formatted.source,
      execution:guest.status, output:guest.output};
  }));
});

test('the shared iteration worker fixture retains its runtime behavior', () => compare('worker_checksum'));

test('Tests discovers the borrowed foreach companion from the worker unit', () => {
  tower.configureModules({entry:'.tower/tests/iteration_parallel_unit.tower'});
  let handle;
  try {
    handle = tower.compileTests();
    let result, output = '';
    do { result = tower.execute(handle, 100000); output += result.output; } while (result.status === 'executing');
    check(root + 'browser/discovery', [{...result, output, tests:tower.testCount(handle)}]);
  } finally {
    if (handle) tower.destroyExecution(handle);
    tower.configureModules(directory);
  }
});
