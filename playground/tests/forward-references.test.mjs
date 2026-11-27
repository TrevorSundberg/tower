import {test} from 'node:test';
import {fixtureSource, guestString, runLLVM, openLLVM, openTower, runStandaloneTest} from './compiler_test_host.mjs';
import {observationImports} from './browser_observations.mjs';
import {foundationFields} from './language_engine_host.mjs';
import {copyText} from './guest_text.mjs';

const input = file => fixtureSource('.tower/tests/forward_inputs/' + file);
const tower = await openTower();
const sessions = new Set();
let rows, event;
const observations = {
  ...observationImports(() => rows),
  parser_open(context, _root, name) {
    const handle = tower.create(input(guestString(context, name)));
    sessions.add(handle);
    return handle;
  },
  parser_close(_context, handle) {
    tower.destroy(handle);
    sessions.delete(handle);
  },
  parser_step(_context, handle) { event = tower.step(handle); },
  parser_pending(context, handle, rule) {
    const name = guestString(context, rule);
    const found = tower.inspect(handle).rules.find(item => item.name === name);
    if (!found) throw new Error("Missing grammar rule " + name);
    return found.pending;
  },
  parser_revision: (_context, handle) => tower.inspect(handle).revision,
  event_text: (context, field) => copyText(context, event[guestString(context, field)]),
  event_offset: () => event.errorOffset,
  forward_foundation_syntax: context => copyText(context, fixtureSource('.tower/foundation_syntax.tower')),
  execute_fixture(context, file) {
    const handle = tower.compile(input(guestString(context, file)));
    try { rows = [tower.execute(handle)]; }
    finally { tower.destroyExecution(handle); }
  },
};

// Keep the assertion interpreter independent of the parser handles it observes.
const checks = await openTower({imports:observations});
function check(name, observed = []) {
  try {
    rows = observed;
    runStandaloneTest(checks, `.tower/tests/forward_browser/${name}_test.tower`);
  } finally {
    for (const open of sessions) tower.destroy(open);
    sessions.clear();
    rows = undefined;
    event = undefined;
  }
}

test('forward rule and token dependencies resolve before root activation', () => {
  check('graph');
});
test('incomplete active grammars fail at activation; unresolved module references fail at EOF', () => {
  check('activation');
});
test('forward rules follow declaration grammar changes without prescanning or changing pinned sessions', () => {
  check('pinned');
});
test('module functions, types and variables resolve forward, preserving initialization order and local scopes', async () => {
  const source = input('module.tower');
  const llvm = await openLLVM();
  const handle = tower.compile(source);
  try {
    const result = tower.execute(handle);
    const fields = foundationFields(result.status === 'done' ? tower.foundation(handle) : undefined);
    check('module', [{...result, ...fields}, await runLLVM(llvm, source), await runLLVM(llvm, fields.foundation)]);
  } finally { tower.destroyExecution(handle); }
});
