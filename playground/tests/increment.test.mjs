import {caseRoster} from './selected_test.mjs';
import {executeSteps, foundationFields} from './language_engine_host.mjs';
import {fixtureSource, guestString, openLLVM, openTower, runLLVM} from './compiler_test_host.mjs';
import {openObservations} from './browser_observations.mjs';

const root = 'tests/increment/';
const directory = root + 'browser/';
const roster = caseRoster('../../scaffolding/' + directory + 'browser_cases.tower');
const tower = await openTower({imports:roster.imports});
const llvm = process.env.TOWER_INTERPRETER_ONLY ? null : await openLLVM();
const fixture = path => fixtureSource('.tower/' + path + '.tower');
let canonical, running;
const check = await openObservations({increment_has_llvm:() => !!llvm}, {
  increment_run(context, path, budget, limit) {
    const handle = tower.compile(fixture(guestString(context, path)));
    try {
      const result = executeSteps(tower, handle, Number(budget), Number(limit));
      const fields = foundationFields(result.status === 'done' ? tower.foundation(handle) : undefined);
      canonical = fields.foundation;
      return [{...result, ...fields}];
    } finally { tower.destroyExecution(handle); }
  },
  increment_reparse() {
    const replay = tower.compileFoundation(canonical);
    try { return [foundationFields(tower.foundation(replay))]; }
    finally { tower.destroyExecution(replay); }
  },
  async increment_link() { return [await runLLVM(llvm, canonical)]; },
  increment_reject(context, key, helperKey) {
    const name = guestString(context, key), helper = guestString(context, helperKey);
    const path = root + name;
    const handle = tower.compileFiles([{path:path + '.tower', text:fixture(path)},
      {path:helper + '.tower', text:fixture(helper)}]);
    try { return [{...tower.execute(handle), name}]; }
    finally { tower.destroyExecution(handle); }
  },
  increment_open(context, name) {
    running = tower.compile(fixture(root + guestString(context, name)));
    return [];
  },
  increment_step(_context, budget) { return [tower.execute(running, Number(budget))]; },
});

roster.register(tower, 'cases', async (entry, chunks, suffix) => {
  try { await check(directory + entry, undefined, chunks, suffix); }
  finally {
    if (running !== undefined) tower.destroyExecution(running);
    running = canonical = undefined;
  }
});
