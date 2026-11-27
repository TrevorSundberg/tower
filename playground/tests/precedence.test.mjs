import {test} from 'node:test';
import {openTower, fixtureSource, guestString} from './compiler_test_host.mjs';
import {runToEnd} from './compiler-fixtures.mjs';
import {moduleText, selectedCases} from './module_case_host.mjs';

const tower = await openTower();
tower.configureModules({entry:'.tower/tests/precedence_inputs/input.tower'});
let source, parser, end, statements;
const check = selectedCases('precedence_cases', {
  precedence_input:(ctx, name) => moduleText(ctx, fixtureSource('.tower/tests/precedence_inputs/' +
    guestString(ctx, name) + '.tower')),
  parse_open(ctx, text) {
    source = guestString(ctx, text);
    parser = tower.create(source);
  },
  parse_reset(ctx, text) {
    source = guestString(ctx, text);
    tower.reset(parser, source);
  },
  parse_finish() {
    const result = runToEnd(tower, parser);
    end = result.end;
    statements = result.events.filter(event => event.status === 'statement');
  },
  parse_field:(ctx, name) => moduleText(ctx, end[guestString(ctx, name)]),
  statement_count:() => statements.length,
  node_count:(_, statement) => statements[statement].nodes.length,
  node_role:(ctx, statement, index) => moduleText(ctx, statements[statement].nodes[index].role ?? ''),
  node_spelling(ctx, statement, index) {
    const {start, end} = statements[statement].nodes[index];
    return moduleText(ctx, source.slice(start, end).replace(/\s+/g, ''));
  },
  parse_format:ctx => moduleText(ctx, tower.format(parser).source),
  parse_cache_hits:() => tower.inspect(parser).grammarCacheHits,
  parse_close() { tower.destroy(parser); parser = undefined; },
  precedence_execute(ctx, text) {
    const handle = tower.compile(guestString(ctx, text));
    try { end = tower.execute(handle, 100000); }
    finally { tower.destroyExecution(handle); }
  },
});

async function run(name) {
  try { await check(name); }
  finally {
    if (parser !== undefined) tower.destroy(parser);
    source = parser = end = statements = undefined;
  }
}

test('formatted annotations retain their direction and captured trees on reparse',
  () => run('annotations'));
test('the linked parser reports conflicting grammars and invalid precedence',
  () => run('conflicts'));
test('editing metadata on one parser invalidates and reuses cached tables',
  () => run('edit'));
test('annotated replacement output reaches the execution host',
  () => run('replacement'));
