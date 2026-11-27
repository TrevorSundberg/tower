import {after, test} from 'node:test';
import {observationSuite} from './node_observations.mjs';
import {readFile} from 'node:fs/promises';
import {readFileSync} from 'node:fs';
import {fixtureSource, guestString, openTower, runSelectedTest} from './compiler_test_host.mjs';
import {loadTower, runToEnd} from '../src/tower-host.mjs';
import {loadLLVM, executeWasm} from '../src/llvm-host.mjs';
import {hoverAt, hoverIndex} from '../src/language-queries.mjs';
import {builtins as grammar, files as sources} from './compiler-fixtures.mjs';

const read = name => readFile(new URL(name, new URL('../../', import.meta.url)));
const compiler = await loadTower(await read(process.env.TOWER_TEST_WASM || 'build/browser-wasi/tower.wasm'), undefined, grammar.foundation,
  undefined, grammar.bedrock, {tower: grammar.tower, builtins: grammar});
const file = (path, text) => ({path, text});
const libraries = Object.entries(grammar).map(([name, text]) => file(name + '.tower', text));
function configure(files) { compiler.configureModules({entry: 'main.tower', library: '.', files: [...libraries, ...files]}); }
function run(source, files, fast = false) {
  configure(files);
  const handle = compiler.compile(source);
  try {
    if (fast) compiler.useFast(handle);
    return compiler.execute(handle, 100000);
  } finally { compiler.destroyExecution(handle); }
}
const scopes = '.tower/compiler/semantic_module_cases/';
const fixture = path => fixtureSource(scopes + path);
const twins = ['left/tools.tower', 'right/tools.tower'].map(path => file(path, fixture('twins/' + path)));
const fixtureRoot = new URL('../../scaffolding/compiler/semantic_module_cases/', import.meta.url);
const encoder = new TextEncoder();
function copyText(context, text, size) {
  const bytes = typeof text === 'string' ? encoder.encode(text) : text;
  const pointer = context.allocate(bytes.length + 1);
  if (!pointer) throw new Error('Cannot copy module test observation');
  const memory = context.memory();
  if (size !== undefined) new DataView(memory.buffer, memory.byteOffset, memory.byteLength).setUint32(Number(size), bytes.length, true);
  memory.set(bytes, pointer);
  memory[pointer + bytes.length] = 0;
  return pointer;
}

// This interpreter runs the assertions. The compiler above receives only the
// selected project's lexical files and its normal grammar libraries.
let inputs, entrySource, result;
const checks = await openTower({imports:{
  scope_reset() { inputs = []; },
  scope_file(context, path, backing) {
    inputs.push(file(guestString(context, path), fixture(guestString(context, backing))));
  },
  scope_execute(context, program, fast) {
    entrySource = fixture(guestString(context, program));
    result = run(entrySource, inputs, Boolean(fast));
  },
  scope_roundtrip(context, program) {
    entrySource = fixture(guestString(context, program));
    configure(inputs);
    const handle = compiler.compile(entrySource);
    try {
      const round = compiler.compileFoundation(compiler.foundation(handle).source);
      try { result = compiler.execute(round, 100000); }
      finally { compiler.destroyExecution(round); }
    } finally { compiler.destroyExecution(handle); }
  },
  scope_field: (context, name, size) => copyText(context, result[guestString(context, name)], size),
  scope_expected: (context, name, size) => copyText(context, readFileSync(new URL(guestString(context, name), fixtureRoot)), size),
  scope_error_offset: () => result.errorOffset,
  scope_error_source(context) {
    const text = result.errorFile === 'main.tower' ? entrySource : inputs.find(input => input.path === result.errorFile).text;
    return copyText(context, text);
  },
}});
// Selecting an assertion entry reuploads its configured files. Only the checks
// and their shared libraries belong to this interpreter's module environment.
checks.configureModules({files: sources.filter(({path}) =>
  path.startsWith(scopes + 'browser/') || path.startsWith('.tower/library/') || path === '.tower/backend/text.tower')});

test('canonical module scopes distinguish identical basenames, functions, nominal types and globals', () => {
  runSelectedTest(checks, scopes + 'browser/identity.tower');
});

test('sibling and transitive declarations cannot satisfy an undeclared dependency', () => {
  runSelectedTest(checks, scopes + 'browser/dependencies.tower');
});

test('open imports diagnose ambiguity at use, while aliases and local declarations disambiguate', () => {
  runSelectedTest(checks, scopes + 'browser/open_imports.tower');
});

test('callable visibility is shared by ordinary functions and templates', () => {
  runSelectedTest(checks, scopes + 'browser/callables.tower');
});

test('a lexical value shadows an alias and indexed calls are not name spellings', () => {
  runSelectedTest(checks, scopes + 'browser/lexical_values.tower');
});

test('aliases preserve canonical identity, dependency order and diamond initialization', () => {
  runSelectedTest(checks, scopes + 'browser/initialization.tower');
});

test('module cleanup retains dependency bindings and runs once after program statements', () => {
  runSelectedTest(checks, scopes + 'browser/cleanup.tower');
});

let projectFiles, inspection, document, completion, llvm, compiled, pending;
after(() => compiler.close());
const checkProject = observationSuite(observe => ({
  scope_inputs(_ctx, useTwins) { projectFiles = new Map(useTwins ? twins.map(f => [f.path, f.text]) : []); },
  scope_put(ctx, path, text) { projectFiles.set(guestString(ctx, path), guestString(ctx, text)); },
  scope_append(ctx, path, text) {
    const key = guestString(ctx, path);
    projectFiles.set(key, projectFiles.get(key) + guestString(ctx, text));
  },
  scope_fixture(ctx, path, backing) { projectFiles.set(guestString(ctx, path), fixture(guestString(ctx, backing))); },
  scope_source:(ctx, path) => copyText(ctx, fixture(guestString(ctx, path))),
  scope_apply() { configure(Array.from(projectFiles, ([path, text]) => file(path, text))); },
  scope_run(ctx, ptr, fast, budget) {
    const handle = compiler.compile(guestString(ctx, ptr));
    try {
      if (fast) compiler.useFast(handle);
      observe(compiler.execute(handle, budget));
    } finally { compiler.destroyExecution(handle); }
  },
  scope_parse(ctx, ptr, format) {
    const handle = compiler.create(guestString(ctx, ptr));
    try {
      const {end} = runToEnd(compiler, handle);
      observe({end, format:format && compiler.format(handle)});
    } finally { compiler.destroy(handle); }
  },
  scope_complete(ctx, ptr) {
    const marked = guestString(ctx, ptr), cursor = marked.indexOf('|');
    completion = compiler.complete(marked.replace('|', ''), Buffer.byteLength(marked.slice(0, cursor)));
    observe(completion);
  },
  scope_label:(ctx, index) => copyText(ctx, completion.options[index].label),
  scope_inspect(ctx, ptr) {
    document = guestString(ctx, ptr);
    inspection = compiler.inspectDocument(document);
    observe(inspection);
  },
  scope_hover(ctx, ptr, offset) {
    observe(hoverAt(hoverIndex(document, inspection), document.indexOf(guestString(ctx, ptr)) + offset));
  },
  scope_foundation(ctx, ptr) {
    const handle = compiler.compile(guestString(ctx, ptr));
    try { observe(compiler.foundation(handle)); }
    finally { compiler.destroyExecution(handle); }
  },
  scope_emit(ctx, ptr, optimize) {
    llvm.configureModules({entry:'main.tower', library:'.', files:[...libraries,
      ...Array.from(projectFiles, ([path, text]) => file(path, text))]});
    compiled = llvm.compile(guestString(ctx, ptr), {optimize:Boolean(optimize)});
    observe(compiled);
  },
  scope_wasm() { pending = executeWasm(compiled).then(observe); },
  scope_pending:() => !!pending,
  live_nodes:() => compiler.exports.tw_live_nodes(),
  live_allocations:() => compiler.exports.tw_live_allocations(),
}), ['scope_project.tower'], async () => {
  try { await pending; } finally { pending = undefined; }
});

test('qualified templates resolve their own dependencies and keep concrete type identity',
  () => checkProject('scope_templates'));
test('qualified enums bind nominal types and members across module scopes',
  () => checkProject('scope_enums'));
test('alias collisions and duplicate aliases are diagnosed, including imported-file coordinates',
  () => checkProject('scope_alias_errors'));
test('declaration-only cycles permit mutually recursive functions through explicit imports',
  () => checkProject('scope_cycles'));
test('rejected grammar cycles cannot publish unfinished dependency snapshots into the module cache',
  () => checkProject('scope_cycle_cache'));
test('explicit foreign declarations coalesce and link to a matching Tower export',
  () => checkProject('scope_foreign'));
test('formatting preserves aliases, comments and escaped identifiers',
  () => checkProject('scope_format'));
test('editing import grammar cannot silently discard the alias capture',
  () => checkProject('scope_capture'));
test('completion offers only visible declarations and qualified members',
  () => checkProject('scope_completion'));
test('colliding names round trip through compilable Foundation and raw/optimized LLVM', async () => {
  llvm = await loadLLVM(await read(process.env.TOWER_TEST_LLVM_WASM || 'build/browser-wasi-llvm/tower-llvm.wasm'), undefined, grammar.foundation,
    undefined, grammar.bedrock, {tower:grammar.tower, builtins:grammar});
  try { await checkProject('scope_collisions'); }
  finally { llvm.close?.(); llvm = compiled = undefined; }
});
test('hover keeps original names and follows an alias to the correct declaration and documentation',
  () => checkProject('scope_hover'));
test('module ownership and cyclic import components are released with programs and queries',
  () => checkProject('scope_release'));
