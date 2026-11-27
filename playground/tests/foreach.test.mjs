import {caseRoster} from './selected_test.mjs';
import {fixtureSource, guestString, openTower, openLLVM} from './compiler_test_host.mjs';
import {openObservations} from './browser_observations.mjs';
import {engineRequests, executeGuest, executeSteps} from './language_engine_host.mjs';

const roster = caseRoster('browser_case_roster.tower');
const tower = await openTower({imports:roster.imports});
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

roster.register(tower, 'foreach', (entry, chunks, suffix) => check(entry, undefined, chunks, suffix));
