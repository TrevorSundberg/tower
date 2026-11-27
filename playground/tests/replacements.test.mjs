import { after, test } from 'node:test';
import {observationSuite} from './node_observations.mjs';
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

let sourceText, pinnedParser, statement, previews;
const checkTree = observationSuite(observe => {
  function publish(result) {
    statements = result.events.filter(event => event.status === 'statement');
    observe({...result, statements});
  }
  return {
    replacement_example:ctx => copyText(ctx, example),
    replacement_base:ctx => copyText(ctx, base),
    replacement_parse(ctx, ptr, withBase) {
      sourceText = (withBase ? base : '') + guestString(ctx, ptr);
      publish(analyze(sourceText));
    },
    replacement_statement(_ctx, index) {
      statement = statements[index];
      previews = undefined;
      observe(statement);
    },
    replacement_node:(_ctx, index) => observe(statement.nodes[index]),
    replacement_expansion:(_ctx, index) => observe(statement.expansions[index]),
    replacement_slice:(ctx, start, end) => copyText(ctx, sourceText.slice(start, end)),
    replacement_shape:ctx => copyText(ctx, JSON.stringify(shape(statement))),
    replacement_code:ctx => copyText(ctx, expandedCode(statement.nodes)),
    replacement_pin(ctx, ptr) { sourceText = guestString(ctx, ptr); pinnedParser = tower.create(sourceText); },
    replacement_reset(ctx, ptr) { sourceText = guestString(ctx, ptr); tower.reset(pinnedParser, sourceText); },
    replacement_finish() { publish({...runToEnd(tower, pinnedParser), snapshot:tower.inspect(pinnedParser)}); },
    replacement_release() { tower.destroy(pinnedParser); pinnedParser = undefined; },
    live_nodes:() => tower.exports.tw_live_nodes(),
    live_allocations:() => tower.exports.tw_live_allocations(),
    preview_count() {
      previews = [...replacementLocations(statement)];
      return previews.length;
    },
    preview_root:(_ctx, index) => previews[index][0],
    preview_steps:(_ctx, index) => previews[index][1].length,
    preview_code(ctx, ptr, count) {
      const memory = ctx.memory();
      const indices = new DataView(memory.buffer, memory.byteOffset + ptr, count * 4);
      const subtree = Array.from({length:count}, (_, i) => statement.nodes[indices.getInt32(i * 4, true)]);
      return copyText(ctx, expandedCode(subtree));
    },
  };
}, ['source_text.tower', 'replacement_session.tower']);

async function treeCase(name) {
  try { await checkTree(name); }
  finally {
    if (pinnedParser !== undefined) tower.destroy(pinnedParser);
    pinnedParser = sourceText = statements = statement = previews = undefined;
  }
}

test('replacement previews attach to nested and repeated subtrees, grouping chain histories',
  () => treeCase('replacement_preview'));
test('real replacement example preserves expression grouping and lowers nested foreach trees',
  () => treeCase('replacement_trees'));
test('generated nodes expose template origins and shared expansion traces; captures retain input spans',
  () => treeCase('replacement_origins'));
test('changed bodies, grammar and lexical rules invalidate templates without poisoning the last revision',
  () => treeCase('replacement_cache'));
test('invalid captures, wrong categories and unclosed bodies fail atomically at their source', () => checkReplacement('invalid_captures'));
test('invalid replacement diagnostics identify the required syntax and template without losing the error location', () => checkReplacement('diagnostics'));
test('template scanner respects strings, comments, nested braces, optional and repeated captures', () => checkReplacement('scanner'));
test('named helper inference never silently leaves a replacement unexpanded in an incompatible context', () => checkReplacement('helper'));
test('long identity nesting moves normalized captures without copying or recursive expansion calls',
  () => treeCase('replacement_identity'));
test('expansion and copying limits fail cleanly and release partially constructed trees',
  () => treeCase('replacement_limits'));
