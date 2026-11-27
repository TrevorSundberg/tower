import {after, test} from 'node:test';
import {observationImports} from './browser_observations.mjs';
import {readFile} from 'node:fs/promises';
import {readFileSync} from 'node:fs';
import {fixtureSource, guestString, openTower, runLLVM, runStandaloneTest} from './compiler_test_host.mjs';
import {loadTower, runToEnd} from '../src/tower-host.mjs';
import {selectedTestSteps} from './selected_test.mjs';
import {copyText} from './guest_text.mjs';
import {copyFormatBytes, formatGuest} from './formatter_host.mjs';
import {foundationFields} from './language_engine_host.mjs';
import {loadLLVM} from '../src/llvm-host.mjs';
import {hoverAt, hoverIndex} from '../src/language-queries.mjs';
import {builtins as grammar, files as sources} from './compiler-fixtures.mjs';

const read = name => readFile(new URL(name, new URL('../../', import.meta.url)));
const compiler = await loadTower(await read(process.env.TOWER_TEST_WASM || 'build/browser-wasi/tower.wasm'), undefined, grammar.foundation,
  undefined, grammar.bedrock, {tower: grammar.tower, builtins: grammar});
after(() => compiler.close());
const file = (path, text) => ({path, text});
const libraries = Object.entries(grammar).map(([name, text]) => file(name + '.tower', text));
function configure(files) { compiler.configureModules({entry: 'main.tower', library: '.', files: [...libraries, ...files]}); }
function execute(source, fast, budget) {
  const handle = compiler.compile(source);
  try {
    if (fast) compiler.useFast(handle);
    return compiler.execute(handle, budget);
  } finally { compiler.destroyExecution(handle); }
}
const scopes = '.tower/compiler/semantic_module_cases/';
const fixture = path => fixtureSource(scopes + path);
const fixtureRoot = new URL('../../scaffolding/compiler/semantic_module_cases/', import.meta.url);

// This interpreter runs the assertions. The compiler above receives only the
// selected project's lexical files and its normal grammar libraries.
let inputs, entrySource, result;
let hoverEntries, llvm, pendingLLVM;
async function executeLLVM(source, files, optimize) {
  llvm ??= await loadLLVM(await read(process.env.TOWER_TEST_LLVM_WASM || 'build/browser-wasi-llvm/tower-llvm.wasm'),
    undefined, grammar.foundation, undefined, grammar.bedrock, {tower:grammar.tower, builtins:grammar});
  llvm.configureModules({entry:'main.tower', library:'.', files:[...libraries, ...files]});
  result = await runLLVM(llvm, source, {optimize});
}

const checks = await openTower({imports:{
  ...observationImports(() => [result]),
  scope_reset() { inputs = []; },
  scope_file(context, path, backing) {
    inputs.push(file(guestString(context, path), fixture(guestString(context, backing))));
  },
  scope_edit(context, path, backing, append) {
    const name = guestString(context, path);
    const input = inputs.find(file => file.path === name);
    if (!input) throw new Error('Missing module to edit: ' + name);
    const text = fixture(guestString(context, backing));
    input.text = append ? input.text + text : text;
  },
  scope_select(context, program) { entrySource = fixture(guestString(context, program)); },
  scope_configure() { configure(inputs); },
  scope_run(_context, fast, budget) { result = execute(entrySource, Boolean(fast), budget); },
  scope_parse() {
    const handle = compiler.create(entrySource);
    try { result = runToEnd(compiler, handle).end; }
    finally { compiler.destroy(handle); }
  },
  scope_format() {
    const {formatted, ...end} = formatGuest(compiler, entrySource);
    result = {...end, formatted:formatted.source, formatError:formatted.error, input:entrySource};
    entrySource = formatted.source;
  },
  scope_foundation() {
    const handle = compiler.compile(entrySource);
    try { result = foundationFields(compiler.foundation(handle)); }
    finally { compiler.destroyExecution(handle); }
    entrySource = result.foundation;
  },
  scope_start_llvm(_context, optimize) { pendingLLVM = executeLLVM(entrySource, inputs, Boolean(optimize)); },
  scope_llvm_ready: () => pendingLLVM === undefined,
  scope_complete(_context, cursor) {
    const completion = compiler.complete(entrySource, cursor);
    result = {error:completion.error, labels:JSON.stringify(completion.options?.map(item => item.label))};
  },
  scope_inspect() { result = compiler.inspectDocument(entrySource); },
  scope_index_hover() { hoverEntries = hoverIndex(entrySource, result); },
  scope_hover(_context, offset) { result = hoverAt(hoverEntries, offset); },
  scope_live_nodes: () => compiler.exports.tw_live_nodes(),
  scope_live_allocations: () => compiler.exports.tw_live_allocations(),
  scope_roundtrip(context, program) {
    entrySource = fixture(guestString(context, program));
    configure(inputs);
    const handle = compiler.compile(entrySource);
    try {
      const formatted = compiler.foundation(handle);
      if (formatted.error !== undefined || typeof formatted.source !== 'string')
        return copyText(context, formatted.error ?? 'Missing Foundation source');
      const round = compiler.compileFoundation(formatted.source);
      try { result = compiler.execute(round, 100000); }
      finally { compiler.destroyExecution(round); }
      return 0;
    } finally { compiler.destroyExecution(handle); }
  },
  scope_field: (context, name, size) => copyFormatBytes(context, result[guestString(context, name)], size),
  scope_expected: (context, name, size) => copyFormatBytes(context, readFileSync(new URL(guestString(context, name), fixtureRoot)), size),
  scope_error_offset: () => result.errorOffset,
  scope_error_source(context) {
    const text = result.errorFile === 'main.tower' ? entrySource : inputs.find(input => input.path === result.errorFile).text;
    return copyText(context, text);
  },
}});
// Selecting an assertion entry reuploads its configured files. Only the checks
// and their shared libraries belong to this interpreter's module environment.
checks.configureModules({files: sources.filter(({path}) =>
  path.startsWith(scopes + 'browser/') || path.startsWith('.tower/library/') ||
  ['.tower/backend/text.tower', '.tower/tests/browser_results.tower', '.tower/tests/browser_engine_results.tower'].includes(path))});

test('canonical module scopes distinguish identical basenames, functions, nominal types and globals', () => {
  runStandaloneTest(checks, scopes + 'browser/identity_test.tower');
});

test('sibling and transitive declarations cannot satisfy an undeclared dependency', () => {
  runStandaloneTest(checks, scopes + 'browser/dependencies_test.tower');
});

test('open imports diagnose ambiguity at use, while aliases and local declarations disambiguate', () => {
  runStandaloneTest(checks, scopes + 'browser/open_imports_test.tower');
});

test('callable visibility is shared by ordinary functions and templates', () => {
  runStandaloneTest(checks, scopes + 'browser/callables_test.tower');
});

test('a lexical value shadows an alias and indexed calls are not name spellings', () => {
  runStandaloneTest(checks, scopes + 'browser/lexical_values_test.tower');
});

test('aliases preserve canonical identity, dependency order and diamond initialization', () => {
  runStandaloneTest(checks, scopes + 'browser/initialization_test.tower');
});

test('module cleanup retains dependency bindings and runs once after program statements', () => {
  runStandaloneTest(checks, scopes + 'browser/cleanup_test.tower');
});

test('qualified templates resolve their own dependencies and keep concrete type identity', () => {
  runStandaloneTest(checks, scopes + 'browser/qualified_templates_test.tower');
});

test('qualified enums bind nominal types and members across module scopes', () => {
  runStandaloneTest(checks, scopes + 'browser/enums_test.tower');
});

test('alias collisions and duplicate aliases are diagnosed, including imported-file coordinates', () => {
  runStandaloneTest(checks, scopes + 'browser/alias_conflicts_test.tower');
});

test('declaration-only cycles permit mutually recursive functions through explicit imports', () => {
  runStandaloneTest(checks, scopes + 'browser/cycles_test.tower', 2000);
});

test('rejected grammar cycles cannot publish unfinished dependency snapshots into the module cache', () => {
  runStandaloneTest(checks, scopes + 'browser/grammar_cycles_test.tower', 2000);
});

test('explicit foreign declarations coalesce and link to a matching Tower export', () => {
  runStandaloneTest(checks, scopes + 'browser/foreign_test.tower');
});

test('formatting preserves aliases, comments and escaped identifiers', () => {
  runStandaloneTest(checks, scopes + 'browser/format_aliases_test.tower', 2000);
});

test('editing import grammar cannot silently discard the alias capture', () => {
  runStandaloneTest(checks, scopes + 'browser/grammar_alias_test.tower', 2000);
});

test('completion offers only visible declarations and qualified members', () => {
  runStandaloneTest(checks, scopes + 'browser/completions_test.tower', 2000);
});

test('colliding names round trip through compilable Foundation and raw/optimized LLVM', async () => {
  // Wasm imports are synchronous. Await each requested LLVM run between
  // interpreter steps, before its Tower caller reads the result.
  try {
    for (const _ of selectedTestSteps(checks, scopes + 'browser/roundtrip_test.tower', 2000,
      {suffix:'_browser_test.tower'}, 8192)) {
      if (pendingLLVM) {
        await pendingLLVM;
        pendingLLVM = undefined;
      }
    }
  } finally {
    try { await pendingLLVM; } finally { pendingLLVM = llvm = undefined; }
  }
});

test('hover keeps original names and follows an alias to the correct declaration and documentation', () => {
  runStandaloneTest(checks, scopes + 'browser/hover_test.tower', 2000);
});

test('module ownership and cyclic import components are released with programs and queries', () => {
  runStandaloneTest(checks, scopes + 'browser/lifetimes_test.tower', 2000);
});
