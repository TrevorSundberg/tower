import {test} from 'node:test';
import {executeSteps, foundationFields} from './language_engine_host.mjs';
import {fixtureSource, guestString, openLLVM, openTower, runLLVM} from './compiler_test_host.mjs';
import {openObservations} from './browser_observations.mjs';

const tower = await openTower();
const llvm = process.env.TOWER_INTERPRETER_ONLY ? null : await openLLVM();
const root = 'tests/increment/';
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

function register(title, entry) {
  test(title, async () => {
    try { await check(root + 'browser/' + entry); }
    finally {
      if (running !== undefined) tower.destroyExecution(running);
      running = canonical = undefined;
    }
  });
}

register('increment example uses ordinary places and standalone calls', 'example');
register('the same increment rules compose in operands, calls, returns, conditions and indices', 'composition');
register('nested operands preserve left-to-right values and capture the assignment target first', 'nested');
register('address operands share checking and lowering for user and builtin calls', 'address');
register('increment and nested calls retain static errors before execution', 'diagnostics');
register('an infinite nested call stays resumable with one-step budgets', 'budget');
