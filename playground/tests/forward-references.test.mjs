import {test} from 'node:test';
import {fixtureSource, guestString, runLLVM, openLLVM, openTower} from './compiler_test_host.mjs';
import {openObservations} from './browser_observations.mjs';
import {foundationFields} from './language_engine_host.mjs';
import {copyText} from './guest_text.mjs';

const input = file => fixtureSource('.tower/tests/forward_inputs/' + file);
const tower = await openTower();
const sessions = new Set();
let event, canonical, llvm;
const run = await openObservations({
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
}, {
  module_run(context, file) {
    const handle = tower.compile(input(guestString(context, file)));
    try {
      const result = tower.execute(handle);
      const fields = foundationFields(result.status === 'done' ? tower.foundation(handle) : undefined);
      canonical = fields.foundation;
      return [{...result, ...fields}];
    } finally { tower.destroyExecution(handle); }
  },
  async module_link(context, file, replay) {
    const source = replay ? canonical : input(guestString(context, file));
    llvm ??= await openLLVM();
    return [await runLLVM(llvm, source)];
  },
  execute_fixture(context, file) {
    const handle = tower.compile(input(guestString(context, file)));
    try { return [tower.execute(handle)]; }
    finally { tower.destroyExecution(handle); }
  },
});

async function check(name) {
  try { await run('tests/forward_browser/' + name); }
  finally {
    for (const open of sessions) tower.destroy(open);
    sessions.clear();
    event = canonical = undefined;
  }
}

test('forward rule and token dependencies resolve before root activation', () => check('graph'));
test('incomplete active grammars fail at activation; unresolved module references fail at EOF', () => check('activation'));
test('forward rules follow declaration grammar changes without prescanning or changing pinned sessions', () => check('pinned'));
test('module functions, types and variables resolve forward, preserving initialization order and local scopes', () => check('module'));
