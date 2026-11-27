import {test} from 'node:test';
import {fixtureSource, guestString, openTower, openLLVM} from './compiler_test_host.mjs';
import {openObservations} from './browser_observations.mjs';
import {engineRequests, executeGuest, executeSteps} from './language_engine_host.mjs';

const tower = await openTower();
const llvm = process.env.TOWER_INTERPRETER_ONLY ? null : await openLLVM();
const root = 'tests/foreach_inputs/';
const directory = {entry:'.tower/' + root + 'input.tower'};
tower.configureModules(directory);
llvm?.configureModules(directory);

const check = await openObservations({}, {
  ...engineRequests(tower, llvm),
  foreach_reject(context, key) {
    const name = guestString(context, key);
    return [{name, ...executeGuest(tower, fixtureSource('.tower/' + root + name + '.tower'))}];
  },
  foreach_discover(context, path, budget) {
    tower.configureModules({entry:guestString(context, path)});
    let handle;
    try {
      handle = tower.compileTests();
      return [{...executeSteps(tower, handle, Number(budget)), tests:tower.testCount(handle)}];
    } finally {
      if (handle) tower.destroyExecution(handle);
      tower.configureModules(directory);
    }
  },
}, 100_000);

function register(title, entry) {
  test(title, () => check(root + 'browser/' + entry));
}

register('foreach copies scalar values, borrows aggregates and evaluates its source once', 'vector_values');
register('foreach preserves ring FIFO order and aliases inherit nominal iteration', 'ring_order');
register('nominal protocols in one module clean up exactly once on break return and nesting', 'protocol_cleanup');
register('foreach inside for and deferred blocks keeps continue targets and cleanup order', 'loop_targets');
register('foreach diagnoses unsupported sources invalid protocols and escaping names', 'diagnostics');
register('foreach formatting is stable and Foundation retains ordinary identifiers', 'format');
register('the shared iteration worker fixture retains its runtime behavior', 'worker_checksum');
register('Tests discovers the borrowed foreach companion from the worker unit', 'discovery');
