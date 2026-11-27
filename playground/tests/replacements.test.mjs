import { after, test } from 'node:test';
import { readFile } from 'node:fs/promises';
import { builtins, files, loadTowerBytes, runToEnd } from './compiler-fixtures.mjs';
import { loadTower as createTower } from '../src/tower-host.mjs';
import { expandedCode } from '../src/expanded-code.mjs';
import { replacementLocations } from '../src/replacement-locations.mjs';
import { fixtureSource, guestString, runStandaloneTest } from './compiler_test_host.mjs';
import { copyText, diagnosticFields, numberField } from './parser_observations.mjs';

const cases = '.tower/tests/replacement_cases/';
const assertionFiles = files.filter(({path}) => (path.startsWith(cases) && !path.startsWith(cases + 'inputs/')) ||
  path === '.tower/compiler/format_diagnostic_cases/session.tower' ||
  path === '.tower/backend/text.tower' || path.startsWith('.tower/library/'));

const wasm = await WebAssembly.compile(await readFile(process.env.TOWER_TEST_WASM ||
  new URL('../../build/browser-wasi/tower.wasm', import.meta.url)));
const tower = await loadTowerBytes(wasm, undefined, builtins.foundation);
const sources = new Map(files.filter(({path}) => path.startsWith(cases + 'inputs/') ||
  path.startsWith('.tower/examples/')).map(({path, text}) => [path.slice('.tower/'.length), text]));
sources.set('fixtures/numeric_token.tower', await readFile(new URL('fixtures/numeric_token.tower', import.meta.url), 'utf8'));

let checks, parsed, statements, event, nodes, pinned, previews;

function finish(handle) {
  parsed = runToEnd(tower, handle);
  statements = parsed.events.filter(item => item.status === 'statement');
  event = nodes = previews = undefined;
  return parsed.end.status === 'done';
}

function analyze(source) {
  const handle = tower.create(source);
  try { return finish(handle); }
  finally { tower.destroy(handle); }
}

after(() => { checks?.close(); tower.close(); });

const observations = {
  diagnostic_read(context, file, edit) {
    if (edit) throw new Error('Replacement fixture requests a fresh parser');
    return analyze(fixtureSource(cases + 'inputs/' + guestString(context, file) + '.tower'));
  },
  ...diagnosticFields(() => parsed.end),
  replacement_revision: () => numberField(parsed.end.revision),
  replacement_previous_revision: () => numberField(parsed.end.previousRevision),
  statement_count: () => statements.length,
  select_statement(_context, index) {
    event = statements[index];
    nodes = event.nodes;
    previews = undefined;
  },
  replacement_file(context, path) {
    const name = guestString(context, path);
    if (!sources.has(name)) throw new Error('Missing replacement input ' + name);
    return copyText(context, sources.get(name));
  },
  replacement_parse: (context, source) => analyze(guestString(context, source)),
  replacement_status: context => copyText(context, parsed.end.status),
  replacement_pin(context, source) {
    if (pinned !== undefined) throw new Error('Replacement session already pinned');
    pinned = tower.create(guestString(context, source));
  },
  replacement_reset: (context, source) => tower.reset(pinned, guestString(context, source)),
  replacement_finish: () => finish(pinned),
  replacement_close() { tower.destroy(pinned); pinned = undefined; },
  replacement_cache_hits: () => numberField(tower.inspect(pinned).grammarCacheHits),
  replacement_live_nodes: () => tower.exports.tw_live_nodes(),
  replacement_live_allocations: () => tower.exports.tw_live_allocations(),
  statement_number: (context, key) => numberField(event[guestString(context, key)]),
  statement_shape: context => copyText(context, JSON.stringify(nodes.map(({label, parent, role, production}) =>
    ({label, parent, role, rule:production !== null})))),
  node_parent: (_context, index) => nodes[index].parent ?? -1,
  node_id: (_context, index) => numberField(nodes[index].id),
  node_role: (context, index) => copyText(context, nodes[index].role ?? ''),
  node_expansion: (_context, index) => numberField(nodes[index].origin.expansion),
  expansion_count: () => event.expansions.length,
  expansion_start: (_context, index) => numberField(event.expansions[index].start),
  expansion_end: (_context, index) => numberField(event.expansions[index].end),
  expansion_has_previous: (_context, index) => event.expansions[index].previous !== null,
  preview_count() {
    previews = [...replacementLocations(event)];
    return previews.length;
  },
  preview_root: (_context, index) => previews[index][0],
  preview_steps: (_context, index) => previews[index][1].length,
  expanded_selection(context, indices, count) {
    if (context.pointerBytes !== 4) throw new Error('Expected four-byte preview indices');
    const memory = context.memory(), view = new DataView(memory.buffer, memory.byteOffset);
    const selection = Array.from({length:count}, (_, i) => nodes[view.getUint32(indices + 4 * i, true)]);
    return copyText(context, expandedCode(selection));
  },
  expanded_code: context => copyText(context, expandedCode(nodes)),
  node_count: () => nodes.length,
  node_label: (context, index) => copyText(context, nodes[index].label),
  node_start: (_context, index) => numberField(nodes[index].start),
  node_end: (_context, index) => numberField(nodes[index].end),
  template_start: (_context, index) => numberField(nodes[index].origin.templateStart),
  template_end: (_context, index) => numberField(nodes[index].origin.templateEnd),
  node_generated: (_context, index) => nodes[index].origin.generated,
};

// Parsing and compiling tests both allocate node IDs. Keep the parser's
// identity sequence intact and reuse the assertion instance across names.
async function checkReplacement(entry, chunks) {
  checks ??= await createTower(wasm, undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower: builtins.tower, builtins, project: {files: assertionFiles}, imports: observations});
  try { runStandaloneTest(checks, cases + entry + '_test.tower', chunks); }
  finally {
    if (pinned !== undefined) tower.destroy(pinned);
    pinned = parsed = statements = event = nodes = previews = undefined;
  }
}

test('replacement previews attach to nested and repeated subtrees, grouping chain histories', () => checkReplacement('previews', 2000));
test('real replacement example preserves expression grouping and lowers nested foreach trees', () => checkReplacement('trees', 2000));
test('generated nodes expose template origins and shared expansion traces; captures retain input spans', () => checkReplacement('origins', 2000));
test('changed bodies, grammar and lexical rules invalidate templates without poisoning the last revision', () => checkReplacement('invalidation', 2000));
test('invalid captures, wrong categories and unclosed bodies fail atomically at their source', () => checkReplacement('invalid_captures'));
test('invalid replacement diagnostics identify the required syntax and template without losing the error location', () => checkReplacement('diagnostics'));
test('template scanner respects strings, comments, nested braces, optional and repeated captures', () => checkReplacement('scanner'));
test('named helper inference never silently leaves a replacement unexpanded in an incompatible context', () => checkReplacement('helper'));
test('long identity nesting moves normalized captures without copying or recursive expansion calls', () => checkReplacement('nesting', 2000));
test('expansion and copying limits fail cleanly and release partially constructed trees', () => checkReplacement('limits', 2000));
