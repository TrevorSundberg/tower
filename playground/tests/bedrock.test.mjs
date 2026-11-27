import { after, test } from 'node:test';
import {observationSuite} from './node_observations.mjs';
import { readFileSync, readdirSync } from 'node:fs';
import { readFile } from 'node:fs/promises';
import { loadTower as createTower, runToEnd } from '../src/tower-host.mjs';
import { guestString } from './guest_text.mjs';
import { requireStatus, runSelectedTest } from './selected_test.mjs';
import { copyText, diagnosticFields, numberField } from './parser_observations.mjs';
const root = new URL('../../scaffolding/', import.meta.url);
const source = path => readFileSync(new URL(path, root), 'utf8');
const builtins = Object.fromEntries(['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower']
  .map(name => [name, source(name + '.tower')]));
const {foundation, foundation_syntax:foundationSyntax, bedrock} = builtins;
const caseRoot = 'tests/bedrock_cases/';
const inputs = new URL(caseRoot + 'inputs/', root);
const fixtures = new Set(['bedrock.tower', 'foundation.tower',
  ...readdirSync(inputs, {withFileTypes:true}).filter(file => file.isFile() && file.name.endsWith('.tower'))
    .map(file => caseRoot + 'inputs/' + file.name)]);
function fixtureSource(path) {
  if (!fixtures.has(path)) throw new Error('Missing Tower fixture ' + path);
  return source(path);
}

const wasm = await WebAssembly.compile(await readFile(process.env.TOWER_TEST_WASM ||
  new URL('../../build/browser-wasi/tower.wasm', import.meta.url)));
const tower = await createTower(wasm, undefined, foundation, undefined, bedrock, {builtins, tower:builtins.tower});
function inspect(source, kind = '') {
  const handle = kind === 'bedrock' ? tower.createBedrock(source) : kind === 'foundation' ? tower.createFoundation(source) : tower.create(source);
  try { const result = runToEnd(tower, handle); return { ...result, formatted: tower.format(handle), snapshot: tower.inspect(handle) }; }
  finally { tower.destroy(handle); }
}
function restore() { tower.configureModules({builtins:{foundation_syntax:foundationSyntax}}); tower.configureBedrock(bedrock); tower.configure(foundation); }

const input = name => fixtureSource(caseRoot + 'inputs/' + name + '.tower');
const entries = ['', 'foundation', 'bedrock'];
let checks, last, inspections, currentSource, pinned;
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
  grammar_output(context, source, size) {
    const execution = tower.compile(guestString(context, source));
    try {
      const result = tower.execute(execution);
      requireStatus(result, 'done');
      return countedText(context, result.output, size);
    } finally { tower.destroyExecution(execution); }
  },
};

async function check(entry) {
  checks ??= await createTower(wasm, undefined, foundation, undefined, bedrock, {
    tower:builtins.tower, builtins, imports:observations,
  });
  // The collector starts at the owner and loads its selected companion.
  const modules = ['library/testing', 'library/vector', 'backend/text',
    'compiler/format_diagnostic_cases/session', caseRoot + 'grammar'];
  if (entry !== 'grammar') modules.push(caseRoot + entry);
  if (['lexicon', 'local_override', 'quoted_capture'].includes(entry)) modules.push('library/test_fixtures');
  if (['local_override', 'quoted_capture'].includes(entry)) modules.push(caseRoot + 'round_trip');
  const companion = caseRoot + entry + '_test';
  const files = [...modules, companion].map(name => ({path:'.tower/' + name + '.tower', text:source(name + '.tower')}));
  inspections = {};
  try { runSelectedTest(checks, '.tower/' + companion + '.tower', 10, {files}); }
  finally {
    if (pinned !== undefined) tower.destroy(pinned);
    pinned = last = currentSource = inspections = undefined;
  }
}

test('foundation inherits bedrock without redeclaring any of its definitions', () => check('inheritance'));

test('shared bedrock whitespace, comments and identifiers affect declarations and ordinary code', async () => {
  try { await check('lexicon'); } finally { restore(); }
});

test('shared grammar rules can be referenced, extended and replaced without a reserved prefix', () => check('grammar'));

test('local overrides preserve inherited bindings in other sessions and canonical grammar names round trip', () => check('local_override'));

test('quoted capture names use shared Identifier decoding and survive template formatting', () => check('quoted_capture'));

let parsedGrammar;
const checkGrammar = observationSuite(observe => {
  function install(operation) {
    try { operation(); }
    catch (error) { observe({error:error.message}); return; }
    observe({});
  }
  return {
    grammar_source(ctx, name) {
      const key = guestString(ctx, name);
      return copyText(ctx, key === 'seed' ? tower.bedrockSeed() : builtins[key]);
    },
    inspect_grammar(ctx, text, kind) {
      parsedGrammar = inspect(guestString(ctx, text), guestString(ctx, kind));
      observe(parsedGrammar);
    },
    grammar_node(_ctx, event, index) { observe(parsedGrammar.events[event].nodes[index]); },
    grammar_nodes:(_ctx, event) => parsedGrammar.events[event].nodes.length,
    grammar_table:(ctx, name) => copyText(ctx, JSON.stringify(parsedGrammar.snapshot[guestString(ctx, name)])),
    grammar_token(ctx, name) {
      const key = guestString(ctx, name);
      observe(parsedGrammar.snapshot.tokens.find(row => row.name === key));
    },
    grammar_span:(_ctx, index) => numberField(parsedGrammar.formatted.spans[index].source),
    install_bedrock(ctx, ptr) {
      const text = guestString(ctx, ptr);
      install(() => tower.configureBedrock(text));
    },
    install_foundation() { install(() => tower.configure(foundation)); },
    set_foundation_syntax(ctx, ptr) { tower.configureModules({builtins:{foundation_syntax:guestString(ctx, ptr)}}); },
    grammar_pin_text(ctx, ptr, asBedrock) {
      const text = guestString(ctx, ptr);
      pinned = asBedrock ? tower.createBedrock(text) : tower.create(text);
    },
    grammar_reset_text:(ctx, ptr) => tower.reset(pinned, guestString(ctx, ptr)),
    grammar_finish() { observe({...runToEnd(tower, pinned), formatted:tower.format(pinned)}); },
    grammar_release() { tower.destroy(pinned); pinned = undefined; },
    grammar_execute(ctx, ptr) {
      const handle = tower.compile(guestString(ctx, ptr));
      try { observe(tower.execute(handle)); }
      finally { tower.destroyExecution(handle); }
    },
    live_nodes:() => tower.exports.tw_live_nodes(),
    live_allocations:() => tower.exports.tw_live_allocations(),
  };
}, ['grammar_session.tower', 'source_text.tower']);

async function grammarCase(name, reset = false) {
  try { await checkGrammar(name); }
  finally {
    if (pinned !== undefined) tower.destroy(pinned);
    pinned = parsedGrammar = undefined;
    if (reset) restore();
  }
}

test('bedrock extends the immutable native seed and round trips through the common formatter',
  () => grammarCase('grammar_seed'));
test('foundation declaration formatting preserves grammar and is stable',
  () => grammarCase('grammar_foundation'));
test('formatting retains declaration order, replace versus extend, holes and comments',
  () => grammarCase('grammar_comments'));
test('bedrock keyword edits affect following declarations, foundation and source without mutating the seed',
  () => grammarCase('grammar_keywords', true));
test('bedrock name tokens affect its following grammar names and downstream source',
  () => grammarCase('grammar_names', true));
test('every file installs token, trivia and declaration-reader edits at the same boundary',
  () => grammarCase('grammar_boundaries'));
test('bedrock installation is atomic, validates semantic captures and is idempotent',
  () => grammarCase('grammar_install', true));
test('import grammar edits must preserve path segments, prefixes and declaration names',
  () => grammarCase('grammar_imports', true));
test('parent import grammar cannot drop the parent/segments roles',
  () => grammarCase('grammar_parent', true));
