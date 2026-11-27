import { after, test } from 'node:test';
import {observationJSON} from './browser_observations.mjs';
import { readFileSync, readdirSync } from 'node:fs';
import { readFile } from 'node:fs/promises';
import { loadTower as createTower, runToEnd } from '../src/tower-host.mjs';
import { guestString } from './guest_text.mjs';
import { runStandaloneTest } from './selected_test.mjs';
import { copyText, diagnosticFields, numberField } from './parser_observations.mjs';
const root = new URL('../../scaffolding/', import.meta.url);
const source = path => readFileSync(new URL(path, root), 'utf8');
const builtins = Object.fromEntries(['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower']
  .map(name => [name, source(name + '.tower')]));
const {foundation, foundation_syntax:foundationSyntax, bedrock} = builtins;
const caseRoot = 'tests/bedrock_cases/';
const inputs = new URL(caseRoot + 'inputs/', root);
const fixtures = new Set(['bedrock.tower', 'foundation.tower', 'foundation_syntax.tower',
  ...readdirSync(inputs, {withFileTypes:true}).filter(file => file.isFile() && file.name.endsWith('.tower'))
    .map(file => caseRoot + 'inputs/' + file.name)]);
function fixtureSource(path) {
  if (!fixtures.has(path)) throw new Error('Missing Tower fixture ' + path);
  return source(path);
}

const wasm = await WebAssembly.compile(await readFile(process.env.TOWER_TEST_WASM ||
  new URL('../../build/browser-wasi/tower.wasm', import.meta.url)));
const tower = await createTower(wasm, undefined, foundation, undefined, bedrock, {builtins, tower:builtins.tower});
function createParser(source, kind) {
  if (kind === 'bedrock') return tower.createBedrock(source);
  if (kind === 'foundation') return tower.createFoundation(source);
  if (kind === '') return tower.create(source);
  throw new Error('Unknown parser entry ' + kind);
}
function inspect(source, kind) {
  const handle = createParser(source, kind);
  try { const result = runToEnd(tower, handle); return { ...result, formatted: tower.format(handle), snapshot: tower.inspect(handle) }; }
  finally { tower.destroy(handle); }
}
function restore() { tower.configureModules({builtins:{foundation_syntax:foundationSyntax}}); tower.configureBedrock(bedrock); tower.configure(foundation); }

const input = name => fixtureSource(caseRoot + 'inputs/' + name + '.tower');
const entries = ['', 'foundation', 'bedrock'];
let checks, last, inspections, currentSource, pinned, configured;
after(() => { checks?.close(); tower.close(); });

function parse(source, entry) {
  const kind = entries[entry];
  if (kind === undefined) throw new Error('Unknown parser entry ' + entry);
  currentSource = source;
  last = inspections[kind] = inspect(source, kind);
  return last.end.status === 'done';
}

function countedText(context, text, size) {
  if (context.pointerBytes !== 4) throw new Error('Bedrock observations require the four-byte guest');
  const pointer = copyText(context, text);
  const memory = context.memory();
  new DataView(memory.buffer, memory.byteOffset).setUint32(size, Buffer.byteLength(text), true);
  return pointer;
}

const observations = {
  diagnostic_read(context, file, edit) {
    if (edit) throw new Error('Expected a fresh Bedrock parser session');
    return parse(input(guestString(context, file)), 0);
  },
  ...diagnosticFields(() => last.end),
  grammar_file(context, path) {
    return copyText(context, fixtureSource(guestString(context, path)));
  },
  grammar_parse: (context, source, entry) => parse(guestString(context, source), entry),
  grammar_pin(context, file) {
    if (pinned !== undefined) throw new Error('Bedrock session already pinned');
    pinned = tower.create(input(guestString(context, file)));
  },
  grammar_reset_pinned: (context, source) => tower.reset(pinned, guestString(context, source)),
  grammar_finish_pinned() {
    last = inspections[''] = {...runToEnd(tower, pinned), snapshot:tower.inspect(pinned)};
    return last.end.status === 'done';
  },
  grammar_input: (context, file) => copyText(context, input(guestString(context, file))),
  grammar_seed: context => copyText(context, tower.bedrockSeed()),
  grammar_open(context, source, entry) {
    if (pinned !== undefined) throw new Error('Bedrock session already pinned');
    pinned = createParser(guestString(context, source), entries[entry]);
  },
  grammar_close() { tower.destroy(pinned); pinned = undefined; },
  grammar_snapshot: (context, field) => copyText(context, observationJSON(last.snapshot[guestString(context, field)])),
  grammar_production_is(context, event, index, name) {
    const node = last.events[event].nodes[index];
    return node.production !== null && node.semantic === guestString(context, name);
  },
  grammar_span_count: () => last.formatted.spans.length,
  grammar_span_offset: (_context, index) => numberField(last.formatted.spans[index].source),
  grammar_has_format_error: () => last.formatted.error !== undefined,
  grammar_pinned_error: context => copyText(context, tower.format(pinned).error),
  grammar_status: context => copyText(context, last.end.status),
  grammar_revision: () => numberField(last.end.revision),
  grammar_pattern: (context, index) => copyText(context, last.snapshot.tokens[index].pattern),
  grammar_live_nodes: () => tower.exports.tw_live_nodes(),
  grammar_live_allocations: () => tower.exports.tw_live_allocations(),
  grammar_configure(context, source, entry) {
    const text = guestString(context, source);
    configured = true;
    try {
      if (entries[entry] === 'bedrock') tower.configureBedrock(text);
      else if (entries[entry] === 'foundation') tower.configure(text);
      else throw new Error('Invalid grammar configuration entry ' + entry);
    } catch (error) { return copyText(context, error.message); }
    return copyText(context, '');
  },
  grammar_configure_syntax(context, source) {
    configured = true;
    tower.configureModules({builtins:{foundation_syntax:guestString(context, source)}});
  },
  grammar_formatted: context => copyText(context, last.formatted.source),
  grammar_event_count: (_context, entry) => inspections[entries[entry]].events.length,
  grammar_event_status: (context, event) => copyText(context, last.events[event].status),
  grammar_event_number: (context, event, field) => numberField(last.events[event][guestString(context, field)]),
  grammar_node_count: (_context, entry, event) => inspections[entries[entry]].events[event].nodes.length,
  grammar_node_parent: (_context, entry, event, node) => inspections[entries[entry]].events[event].nodes[node].parent ?? -1,
  grammar_node_text: (context, entry, event, node, field) =>
    copyText(context, inspections[entries[entry]].events[event].nodes[node][guestString(context, field)]),
  grammar_node_number: (context, event, node, field) => numberField(last.events[event].nodes[node][guestString(context, field)]),
  grammar_symbol_index(context, entry, table, key) {
    const name = guestString(context, key);
    return inspections[entries[entry]].snapshot[guestString(context, table)].findIndex(row => row.name === name);
  },
  bedrock_token_count: () => inspections.bedrock.snapshot.tokens.length,
  bedrock_token_name: (context, index) => copyText(context, inspections.bedrock.snapshot.tokens[index].name),
  grammar_token_record(context, entry, index) {
    const token = inspections[entries[entry]].snapshot.tokens[index];
    return copyText(context, JSON.stringify(token));
  },
  grammar_install(context, source) {
    configured = true;
    tower.configureBedrock(guestString(context, source));
    tower.configure(foundation);
  },
  highlight_count: () => last.snapshot.highlights.length,
  highlight_field(context, index, field) {
    const item = last.snapshot.highlights[index], key = guestString(context, field);
    return copyText(context, key === 'text' ? currentSource.slice(item.start, item.end) : item[key]);
  },
  grammar_expected(context, file, size) {
    const name = guestString(context, file);
    if (!/^[a-z_]+$/.test(name)) throw new Error('Invalid Bedrock oracle name');
    return countedText(context, readFileSync(new URL(name + '.expected', inputs), 'utf8'), size);
  },
  grammar_output(context, source, size, status, truncated) {
    const execution = tower.compile(guestString(context, source));
    try {
      const result = tower.execute(execution);
      const terminal = copyText(context, result.status);
      const memory = context.memory(), view = new DataView(memory.buffer, memory.byteOffset);
      view.setUint32(status, terminal, true);
      view.setInt32(truncated, typeof result.outputTruncated === 'boolean' ? Number(result.outputTruncated) : -1, true);
      return countedText(context, result.output, size);
    } finally { tower.destroyExecution(execution); }
  },
};

const modules = ['library/testing', 'library/vector', 'library/test_fixtures', 'backend/text',
  'compiler/format_diagnostic_cases/session'];
const files = [...modules.map(name => name + '.tower'),
  ...readdirSync(new URL(caseRoot, root)).filter(name => name.endsWith('.tower')).map(name => caseRoot + name)]
  .map(name => ({path:'.tower/' + name, text:source(name)}));

async function check(entry, chunks) {
  checks ??= await createTower(wasm, undefined, foundation, undefined, bedrock, {
    tower:builtins.tower, builtins, imports:observations,
  });
  inspections = {};
  try { runStandaloneTest(checks, '.tower/' + caseRoot + entry + '_test.tower', chunks, {files}); }
  finally {
    if (pinned !== undefined) tower.destroy(pinned);
    pinned = last = currentSource = inspections = undefined;
    if (configured) { restore(); configured = false; }
  }
}

test('foundation inherits bedrock without redeclaring any of its definitions', () => check('inheritance'));
test('shared bedrock whitespace, comments and identifiers affect declarations and ordinary code', () => check('lexicon'));
test('shared grammar rules can be referenced, extended and replaced without a reserved prefix', () => check('grammar'));
test('local overrides preserve inherited bindings in other sessions and canonical grammar names round trip', () => check('local_override'));
test('quoted capture names use shared Identifier decoding and survive template formatting', () => check('quoted_capture'));
test('bedrock extends the immutable native seed and round trips through the common formatter', () => check('seed', 2000));
test('foundation declaration formatting preserves grammar and is stable', () => check('foundation_format', 2000));
test('formatting retains declaration order, replace versus extend, holes and comments', () => check('format_order', 2000));
test('bedrock keyword edits affect following declarations, foundation and source without mutating the seed', () => check('keywords', 2000));
test('bedrock name tokens affect its following grammar names and downstream source', () => check('name_tokens', 2000));
test('every file installs token, trivia and declaration-reader edits at the same boundary', () => check('token_boundary', 2000));
test('bedrock installation is atomic, validates semantic captures and is idempotent', () => check('atomic_install', 2000));
test('import grammar edits must preserve path segments, prefixes and declaration names', () => check('import_captures', 2000));
test('parent import grammar cannot drop the parent/segments roles', () => check('parent_capture', 2000));
