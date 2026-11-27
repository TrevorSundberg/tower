import {caseRoster} from './selected_test.mjs';
import {fixtureSource, guestString, openTower} from './compiler_test_host.mjs';
import {copyText} from './guest_text.mjs';
import {runToEnd} from './compiler-fixtures.mjs';
import {openObservations} from './browser_observations.mjs';

const roster = caseRoster('../../scaffolding/tests/precedence_inputs/browser/browser_cases.tower');
const root = 'tests/precedence_inputs/';
const tower = await openTower({imports:roster.imports});
tower.configureModules({entry:'.tower/' + root + 'input.tower'});
const sessions = new Set();
let events;
const check = await openObservations({
  precedence_source(context, name) {
    return copyText(context, fixtureSource('.tower/' + root + guestString(context, name) + '.tower'));
  },
  precedence_open(context, source) {
    const handle = tower.create(guestString(context, source));
    sessions.add(handle);
    return handle;
  },
  precedence_close(_context, handle) {
    tower.destroy(handle);
    sessions.delete(handle);
  },
  precedence_reset: (context, handle, source) => tower.reset(handle, guestString(context, source)),
  precedence_format: (context, handle) => copyText(context, tower.format(handle).source),
  precedence_event_count: () => events.length,
  precedence_status: (context, i) => copyText(context, events[i].status),
  precedence_node_count: (_context, i) => events[i].nodes.length,
  precedence_role: (context, i, j) => copyText(context, events[i].nodes[j].role ?? ''),
  precedence_start: (_context, i, j) => events[i].nodes[j].start,
  precedence_end: (_context, i, j) => events[i].nodes[j].end,
}, {
  precedence_parse(_context, handle) {
    const result = runToEnd(tower, handle);
    events = result.events;
    return [result.end];
  },
  precedence_inspect: (_context, handle) => [tower.inspect(handle)],
  precedence_execute(context, source, budget) {
    const handle = tower.compile(guestString(context, source));
    try { return [tower.execute(handle, Number(budget))]; }
    finally { tower.destroyExecution(handle); }
  },
});

roster.register(tower, 'cases', async (entry, chunks, suffix) => {
  try { await check(root + 'browser/' + entry, undefined, chunks, suffix); }
  finally {
    for (const handle of sessions) tower.destroy(handle);
    sessions.clear();
    events = undefined;
  }
});
