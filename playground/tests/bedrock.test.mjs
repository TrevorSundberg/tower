import { after, test } from 'node:test';
import {observationJSON, openObservations} from './browser_observations.mjs';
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

const observe = await openObservations();

test('foundation inherits bedrock without redeclaring any of its definitions', () => check('inheritance'));

test('shared bedrock whitespace, comments and identifiers affect declarations and ordinary code', async () => {
  try { await check('lexicon'); } finally { restore(); }
});

test('shared grammar rules can be referenced, extended and replaced without a reserved prefix', () => check('grammar'));

test('local overrides preserve inherited bindings in other sessions and canonical grammar names round trip', () => check('local_override'));

test('quoted capture names use shared Identifier decoding and survive template formatting', () => check('quoted_capture'));

const verify = (name, rows) => observe('tests/bedrock_cases/' + name, rows);

function diagnostic(action) {
  try { action(); return ''; }
  catch (error) { return error.message; }
}

function roundtrip(first, second) {
  return {status:first.end.status, replay:second.end.status, formatted:first.formatted.source,
    reparsed:second.formatted.source, rules:observationJSON(first.snapshot.rules), replayRules:observationJSON(second.snapshot.rules),
    tokens:observationJSON(first.snapshot.tokens), replayTokens:observationJSON(second.snapshot.tokens)};
}

test('bedrock extends the immutable native seed and round trips through the common formatter', () => {
  const seed = tower.bedrockSeed();
  const seedStatus = inspect(seed, 'bedrock').end.status;
  const first = inspect(bedrock, 'bedrock');
  const second = inspect(first.formatted.source, 'bedrock');
  const declaration = first.events.find(event => event.nodes[0].semantic === 'parse');
  verify('seed', [{...roundtrip(first, second), seed, seedStatus,
    header:JSON.stringify(first.events.slice(0, 4).map(event => event.nodes[0].semantic)),
    productions:JSON.stringify(declaration.nodes.filter(node => node.production !== null).map(node => node.semantic))}]);
});

test('foundation declaration formatting preserves grammar and is stable', () => {
  const first = inspect(foundationSyntax, 'foundation');
  const second = inspect(first.formatted.source, 'foundation');
  verify('foundation_format', [{...roundtrip(first, second), size:Buffer.byteLength(foundationSyntax)},
    ...first.formatted.spans.map(span => ({offset:span.source}))]);
});

test('formatting retains declaration order, replace versus extend, holes and comments', () => {
  const source = "import foundation;\n// before\nparse Expression = Identifier | Number;\nparse Statement = Expression ';';\n" +
    "parse Expression |= 'one' => replace { /* template */ 1 };\n" +
    "parse /* inside */ Expression = Identifier | Number;\n" +
    "parse Expression |= 'two' => replace { 2 };\n// after\n";
  const first = inspect(source);
  const formatted = first.formatted.source, second = inspect(formatted);
  const use = inspect(formatted + 'two;');
  verify('format_order', [{...roundtrip(first, second), use:use.end.status,
    labels:JSON.stringify(use.events.at(-1).nodes.map(node => node.label)),
    formatError:use.formatted.error !== undefined, useSource:use.formatted.source}]);
});

test('bedrock keyword edits affect following declarations, foundation and source without mutating the seed', () => {
  const seed = tower.bedrockSeed();
  let declarationSeen = false, tokenSeen = false, skipSeen = false;
  const edited = bedrock.replaceAll("'parse'", "'rule'").replaceAll("'token'", "'lex'").replaceAll("'skip'", "'ignore'")
    .split('\n').map(line => {
      let result = line;
      if (declarationSeen) result = result.replace(/^parse /, 'rule ');
      if (tokenSeen) result = result.replace(/^((?:\[[^\]]+\]\s*)*)token /, '$1lex ');
      if (skipSeen) result = result.replace(/^((?:\[[^\]]+\]\s*)*)skip /, '$1ignore ');
      if (line.startsWith('parse GrammarDeclaration ')) declarationSeen = true;
      if (line.startsWith('parse GrammarTokenDeclaration ')) tokenSeen = true;
      if (line.startsWith('parse GrammarSkipDeclaration ')) skipSeen = true;
      return result;
    }).join('\n');
  const pinned = tower.create('import foundation;\nprint(7);');
  try {
    tower.configureBedrock(edited);
    const editedStatus = inspect(edited, 'bedrock').end.status;
    const error = diagnostic(() => tower.configure(foundation));
    const adapted = foundationSyntax.replace(/^parse /gm, 'rule ').replace(/^((?:\[[^\]]+\]\s*)*)token /gm, '$1lex ').replace(/^((?:\[[^\]]+\]\s*)*)skip /gm, '$1ignore ');
    tower.configureModules({builtins:{foundation_syntax:adapted}});
    tower.configure(foundation);
    const result = inspect("import foundation;\nrule Statement |= 'show' $value:CoreOperand ';' => replace { print($value); };show 42;");
    const labels = JSON.stringify(result.events.at(-1).nodes.map(node => node.label));
    const exec = tower.compile("import foundation;\nrule Statement |= 'show' $value:CoreOperand ';' => replace { print($value); };show 42;");
    let output;
    try { output = tower.execute(exec).output; } finally { tower.destroyExecution(exec); }
    // Reset rebuilds the owned module from the current explicit import inputs.
    tower.reset(pinned, "import foundation;\nparse Extra = Number;print(7);");
    const oldSyntax = runToEnd(tower, pinned).end.status;
    tower.reset(pinned, "import foundation;\nrule Extra = Number;print(7);");
    const reset = runToEnd(tower, pinned);
    verify('keywords', [{editedStatus, error, status:result.end.status, labels, output, oldSyntax,
      reset:reset.end.status, premature:inspect(edited.replace(/^parse /gm, 'rule '), 'bedrock').end.status,
      seed, current:tower.bedrockSeed()}]);
  } finally { tower.destroy(pinned); restore(); }
});

test('bedrock name tokens affect its following grammar names and downstream source', () => {
  const edited = bedrock.replace('[A-Za-z_][A-Za-z0-9_]*', '[A-Za-z_][A-Za-z0-9_-]*');
  try {
    tower.configureBedrock(edited); tower.configure(foundation);
    verify('name_tokens', [inspect('import foundation;\nparse extra-rule = Number;').end,
      inspect(edited + 'parse extra-rule = Identifier;', 'bedrock').end]);
  } finally { restore(); }
});

test('every file installs token, trivia and declaration-reader edits at the same boundary', () => {
  const rows = [];
  for (const kind of ['bedrock', 'foundation', '']) {
    const identifier = 'token Identifier = /ffff[A-Za-z_][A-Za-z0-9_]*/ as identifier;';
    const source = identifier + '\ntoken String = /[a-z]+/;';
    const result = inspect(source, kind);
    const strings = 'token String = /~[^~]*~/ as string;';
    rows.push({...result.end, events:result.events.length, start:source.indexOf('String'),
      pattern:result.snapshot.tokens.find(t => t.name === 'Identifier').pattern,
      trivia:inspect('skip Whitespace = /[ ~\\t\\r\\n]+/;parse~Extra~=~Identifier;', kind).end.status,
      quotes:inspect(strings + "parse Extra = 'x';", kind).end.status,
      tildes:inspect(strings + 'parse Extra = ~x~;', kind).end.status});
  }
  verify('token_boundary', rows);
});

test('bedrock installation is atomic, validates semantic captures and is idempotent', () => {
  const invalid = bedrock.replace('$name:Identifier', '$wrong:Identifier');
  const error = diagnostic(() => tower.configureBedrock(invalid));
  const retained = inspect('import foundation;\nprint(1);');
  const nodes = tower.exports.tw_live_nodes(), allocations = tower.exports.tw_live_allocations();
  tower.configureBedrock(bedrock); tower.configureBedrock(bedrock);
  const rows = [{error, status:retained.end.status, nodes, allocations},
    {nodes:tower.exports.tw_live_nodes(), allocations:tower.exports.tw_live_allocations()}];
  const handle = tower.createBedrock(bedrock);
  try {
    rows.push(runToEnd(tower, handle).end);
    tower.reset(handle, invalid);
    rows.push({...runToEnd(tower, handle).end, formatError:tower.format(handle).error});
    tower.reset(handle, bedrock);
    rows.push(runToEnd(tower, handle).end);
  } finally { tower.destroy(handle); }
  rows.push({nodes:tower.exports.tw_live_nodes(), allocations:tower.exports.tw_live_allocations()});
  verify('atomic_install', rows);
});

test('import grammar edits must preserve path segments, prefixes and declaration names', () => {
  const rows = [];
  for (const [before,after] of [
    ['$segment:Identifier','Identifier'],
    ['$previous:ImportPath','ImportPath'],
    ['$name:ImportName','ImportName'],
  ]) {
    const error = diagnostic(() => tower.configureBedrock(bedrock.replaceAll(before,after)));
    rows.push({error, status:inspect('import foundation;\nprint(1);').end.status});
  }
  verify('import_captures', rows);
});

test('parent import grammar cannot drop the parent/segments roles',()=>{
  verify('parent_capture', ['parent', 'segments'].map(capture => ({
    error:diagnostic(() => tower.configureBedrock(bedrock.replace('$'+capture+':', ''))),
  })));
});
