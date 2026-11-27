import {test} from 'node:test';
import {fixtureSource, openTower} from './compiler_test_host.mjs';
import {runToEnd} from './compiler-fixtures.mjs';
import {openObservations} from './browser_observations.mjs';

const tower = await openTower();
const check = await openObservations();
const root = 'tests/precedence_inputs/';
tower.configureModules({entry:'.tower/' + root + 'input.tower'});
const fixture = name => fixtureSource('.tower/' + root + name + '.tower');

function parse(source) {
  const handle = tower.create(source);
  try {
    const result = runToEnd(tower, handle);
    return {...result, formatted:result.end.status === 'done' ? tower.format(handle).source : undefined};
  } finally { tower.destroy(handle); }
}

// Each statement carries its ordered capture roles and byte spans.
function captures(result, source) {
  const statements = result.events.filter(event => event.status === 'statement');
  const trees = statements.map(({nodes}) => nodes.filter(node => ['value', 'left', 'right'].includes(node.role))
    .map(node => node.role + '=' + source.slice(node.start, node.end).replace(/\s+/g, '')).join(' '));
  return {...result.end, count:trees.length, ...trees};
}

test('formatted annotations retain their direction and captured trees on reparse', () => {
  const rows = [];
  for (const name of ['left', 'left_alias', 'right', 'right_alias']) {
    const source = fixture(name), first = parse(source);
    const second = parse(first.formatted);
    rows.push({...captures(first, source), formatted:first.formatted, reparsed:second.formatted},
      captures(second, first.formatted));
  }
  check(root + 'browser/format', rows);
});

test('the linked parser reports conflicting grammars and invalid precedence', () => {
  const names = ['nonassoc_chain', 'shift_reduce', 'mixed_shift_reduce', 'reduce_reduce', 'zero_level', 'overflowing_level'];
  check(root + 'browser/diagnostics', names.map(name => ({name, ...parse(fixture(name)).end})));
});

test('editing metadata on one parser invalidates and reuses cached tables', () => {
  const handle = tower.create(fixture('left'));
  try {
    const rows = ['left', 'right', 'left'].map(name => {
      const source = fixture(name);
      tower.reset(handle, source);
      return captures(runToEnd(tower, handle), source);
    });
    rows.push(tower.inspect(handle));
    check(root + 'browser/cache', rows);
  } finally { tower.destroy(handle); }
});

test('annotated replacement output reaches the execution host', () => {
  const handle = tower.compile(fixture('replacement'));
  try { check(root + 'browser/output', [tower.execute(handle, 100000)]); }
  finally { tower.destroyExecution(handle); }
});
