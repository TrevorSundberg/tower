import { after, test } from 'node:test';
import {openObservations} from './browser_observations.mjs';
import { readFile } from 'node:fs/promises';
import { builtins, files, loadTowerBytes, runToEnd } from './compiler-fixtures.mjs';
import { loadTower as createTower } from '../src/tower-host.mjs';
import { expandedCode } from '../src/expanded-code.mjs';
import { replacementLocations } from '../src/replacement-locations.mjs';
import { fixtureSource, guestString, runSelectedTest } from './compiler_test_host.mjs';
import { copyText, diagnosticFields, numberField } from './parser_observations.mjs';

const cases = '.tower/tests/replacement_cases/';
const assertionFiles = files.filter(({path}) => (path.startsWith(cases) && !path.startsWith(cases + 'inputs/')) ||
  path === '.tower/compiler/format_diagnostic_cases/session.tower' ||
  path === '.tower/backend/text.tower' || path.startsWith('.tower/library/'));

const wasm = await WebAssembly.compile(await readFile(process.env.TOWER_TEST_WASM ||
  new URL('../../build/browser-wasi/tower.wasm', import.meta.url)));
const tower = await loadTowerBytes(wasm, undefined, builtins.foundation);
let checks, parsed, statements, nodes;
after(() => { checks?.close(); tower.close(); });

const observations = {
  diagnostic_read(context, file, edit) {
    if (edit) throw new Error('Replacement fixture requests a fresh parser');
    parsed = analyze(fixtureSource(cases + 'inputs/' + guestString(context, file) + '.tower'));
    statements = parsed.events.filter(event => event.status === 'statement');
    return parsed.end.status === 'done';
  },
  ...diagnosticFields(() => parsed.end),
  replacement_revision: () => numberField(parsed.end.revision),
  replacement_previous_revision: () => numberField(parsed.end.previousRevision),
  statement_count: () => statements.length,
  select_statement(_context, index) { nodes = statements[index].nodes; },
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
async function checkReplacement(entry) {
  checks ??= await createTower(wasm, undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower: builtins.tower, builtins, project: {files: assertionFiles}, imports: observations});
  try { runSelectedTest(checks, cases + entry + '_test.tower', undefined, {suffix:'_browser_test.tower'}); }
  finally { parsed = statements = nodes = undefined; }
}

const observe = await openObservations();
const check = (name, rows) => observe('tests/replacement_cases/' + name, rows);
// A JSON string cannot contain a literal NUL. Keep each label's boundary.
const labels = event => event.nodes.map(node => JSON.stringify(node.label)).join('\0');
function nodeWords(nodes, value, signed) {
  const words = Buffer.alloc(nodes.length * 4);
  nodes.forEach((node, index) => {
    if (signed) words.writeInt32LE(value(node), index * 4);
    else words.writeUInt32LE(value(node), index * 4);
  });
  return words;
}
const example = await readFile(new URL('../../scaffolding/examples/replacements.tower', import.meta.url), 'utf8');
const base = await readFile(new URL('fixtures/numeric_token.tower', import.meta.url), 'utf8') +
  "parse Expression = Identifier | Number;parse Statement = Expression ';';";
function analyze(source) {
  const handle = tower.create(source);
  try { return { ...runToEnd(tower, handle), snapshot: tower.inspect(handle) }; }
  finally { tower.destroy(handle); }
}
function shape(event) {
  return event.nodes.map(({ label, parent, role, production }) => ({ label, parent, role, rule: production !== null }));
}

test('replacement previews attach to nested and repeated subtrees, grouping chain histories', () => {
  const statements = analyze(example).events.filter(event => event.status === 'statement');
  const previews = statements.map(event => [...replacementLocations(event)].map(([index, traces]) => {
    const children = event.nodes.map(() => []);
    event.nodes.forEach((node, i) => { if (node.parent !== null) children[node.parent].push(i); });
    const pending = [index], nodes = [];
    while (pending.length) { const i = pending.pop(); nodes.push(event.nodes[i]); pending.push(...children[i].slice().reverse()); }
    return { text: expandedCode(nodes), steps: traces.length };
  }));
  check('previews', previews.map(items => ({count:items.length, ...Object.fromEntries(items.flatMap(
    ({text, steps}, i) => [['text' + i, text], ['steps' + i, steps]]))})));
});

test('real replacement example preserves expression grouping and lowers nested foreach trees', () => {
  const result = analyze(example);
  const statements = result.events.filter(event => event.status === 'statement');
  const prefix = example.slice(0, example.indexOf('\nincrement(2 * 3);'));
  const plain = analyze(prefix + '\n2 * 3 + 1;');
  const reparsed = analyze(prefix + statements.map(event => expandedCode(event.nodes)).join('\n'));
  const item = statements[2].nodes.find(node => node.role === 'item');
  const rows = statements.map(event => ({count:event.replacementCount, code:expandedCode(event.nodes),
    ids:nodeWords(event.nodes, node => node.id, false), parents:nodeWords(event.nodes, node => node.parent ?? -1, true),
    labels:labels(event), copied:event.copiedNodes}));
  check('trees', [{...result.end, count:statements.length, plain:plain.end.status, replay:reparsed.end.status,
    original:JSON.stringify(shape(statements[0])), unexpanded:JSON.stringify(shape(plain.events.at(-1))),
    shapes:JSON.stringify(statements.map(shape)), roundtrip:JSON.stringify(reparsed.events.filter(e => e.status === 'statement').map(shape)),
    item:item.label, span:example.slice(item.start, item.end)}, ...rows]);
});

test('generated nodes expose template origins and shared expansion traces; captures retain input spans', () => {
  const source = base + "parse Expression |= 'one' => replace { 1 };" +
    "parse Expression |= 'alias' => replace { one };alias;";
  const { end, events } = analyze(source);
  const event = events.at(-1), literal = event.nodes.find(node => node.label === '1');
  const trace = event.expansions[literal.origin.expansion];
  check('origins', [{...end, invocation:source.slice(literal.start, literal.end),
    template:source.slice(literal.origin.templateStart, literal.origin.templateEnd), generated:literal.origin.generated,
    expansion:source.slice(trace.start, trace.end), previous:trace.previous !== null, expansions:event.expansions.length,
    replacements:event.replacementCount}]);
});

test('changed bodies, grammar and lexical rules invalidate templates without poisoning the last revision', () => {
  const live = analyze(base + "parse Leaf = 'b';parse Expression |= Leaf;" +
    "parse Leaf = 'b' => replace { 1 };parse Expression |= 'c' => replace { b };c;" +
    "parse Leaf = 'b' => replace { 2 };c;");
  const uses = live.events.filter(event => event.status === 'statement');
  const rows = [{...live.end, first:labels(uses[0]), second:labels(uses[1])}];
  const prefix = base + "parse Expression |= 'one' => replace { 1 };" +
    "parse Expression |= 'alias' => replace { one };";
  const source = prefix + "alias;parse Expression = Identifier | Number | 'one' => replace { 2 };alias;";
  // A handler after an alternation applies to every alternative. This example
  // is recursive through Number and must stop with a source-positioned error.
  const recursive = analyze(source);
  rows.push({...recursive.end, invocation:source.lastIndexOf('alias;')});

  const handle = tower.create(prefix + 'alias;');
  try {
    const first = runToEnd(tower, handle); rows.push(first.end);
    tower.reset(handle, prefix.replace('replace { 1 }', 'replace { 2 }') + 'alias;');
    const second = runToEnd(tower, handle); rows.push({...second.end, labels:labels(second.events.at(-1))});
    tower.reset(handle, '\n\n' + prefix + 'alias;');
    const moved = runToEnd(tower, handle);
    const literal = moved.events.at(-1).nodes.find(node => node.label === '1');
    rows.push({...moved.end, template:literal.origin.templateStart, position:('\n\n' + prefix).indexOf('1 }')});
    tower.reset(handle, prefix + 'alias;');
    rows.push({...runToEnd(tower, handle).end, hits:tower.inspect(handle).grammarCacheHits});
  } finally { tower.destroy(handle); }
  const lexical = analyze(prefix + 'token Number = /@[0-9]+/ as number;');
  rows.push(lexical.end);
  check('invalidation', rows);
});

test('invalid captures, wrong categories and unclosed bodies fail atomically at their source', () => checkReplacement('invalid_captures'));

test('invalid replacement diagnostics identify the required syntax and template without losing the error location', () => checkReplacement('diagnostics'));

test('template scanner respects strings, comments, nested braces, optional and repeated captures', () => checkReplacement('scanner'));

test('named helper inference never silently leaves a replacement unexpanded in an incompatible context', () => checkReplacement('helper'));

test('long identity nesting moves normalized captures without copying or recursive expansion calls', () => {
  const depth = 400;
  const source = base + "parse Expression |= 'keep' '(' $value:Expression ')' => replace { $value };" +
    'keep('.repeat(depth) + '42' + ')'.repeat(depth) + ';';
  const { end, events } = analyze(source);
  const event = events.at(-1);
  check('nesting', [{...end, depth, replacements:event.replacementCount, copied:event.copiedNodes,
    generated:event.generatedNodes, labels:labels(event)}]);
});

test('expansion and copying limits fail cleanly and release partially constructed trees', () => {
  const nodes = tower.exports.tw_live_nodes(), allocations = tower.exports.tw_live_allocations();
  const discarded = analyze(base + "parse Expression |= 'again' => replace { again };" +
    "parse Expression |= 'drop' '(' $value:Expression ')' => replace { 1 };drop(again);");
  const rows = [discarded.end];
  const duplication = base + "parse Expression |= 'pair' '(' Expression ',' Expression ')';" +
    "parse Expression |= 'dup' '(' $value:Expression ')' => replace { pair($value, $value) };" +
    'dup('.repeat(16) + '1' + ')'.repeat(16) + ';';
  const copied = analyze(duplication);
  rows.push({...copied.end, nodes:tower.exports.tw_live_nodes(), allocations:tower.exports.tw_live_allocations()});
  const broad = base + "parse Block = '{' Statement* '}';parse Statement |= Block;" +
    "parse Expression |= 'leaf' => replace { 1 };{" + 'leaf;'.repeat(4100) + '}';
  const expanded = analyze(broad);
  rows.push({...expanded.end, nodes:tower.exports.tw_live_nodes(), allocations:tower.exports.tw_live_allocations()}, {nodes, allocations});
  check('limits', rows);
});
