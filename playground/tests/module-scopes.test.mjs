import {test} from 'node:test';
import {openObservations} from './browser_observations.mjs';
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
const observe = await openObservations();
const verify = (name, rows) => observe('compiler/semantic_module_cases/browser/' + name, rows);
const executions = (source, files) => [run(source, files), run(source, files, true)];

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

test('qualified templates resolve their own dependencies and keep concrete type identity', () => {
  const rows = [];
  const files = [file('model_types.tower', `import tower;
fn Box(T: type): type { struct Result { value: T; } return Result; }
fn identity(T: type, value: T): T { return value; }
fn hidden(): i32 { return 9; }
fn local(T: type, value: T): i32 { return hidden(); }`)];
  rows.push(...executions(`import tower; import model_types as types; fn hidden(): i32 { return 99; }
var box: types.Box(i32); box.value = types.identity(i32, 42);
print(box.value); print(types.local(i32, 1));
var p = alloc(types.Box(i32), 1); p.value = 7; print(p.value); free(p);`, files));
  verify('qualified_templates', rows);
});

test('qualified enums bind nominal types and members across module scopes', () => {
  const rows = [];
  const files = [file('left.tower', 'import tower; enum Mode: u32 { Ready = 4 }'),
    file('right.tower', 'import tower; enum Mode: u32 { Ready = 8 }')];
  rows.push(...executions('import tower; import left as a; import right as b; var m: a.Mode = a.Mode.Ready; print(convert(u32, m)); print(convert(u32, b.Mode.Ready));', files));
  rows.push(run('import tower; import left as a; import right as b; var m: a.Mode = b.Mode.Ready;', files));
  verify('enums', rows);
});

test('alias collisions and duplicate aliases are diagnosed, including imported-file coordinates', () => {
  const rows = [];
  rows.push(run('import tower; import left.tools as lib; import right.tools as lib;', twins));
  rows.push(run('import tower; import left.tools as helper; fn helper(): i32 { return 0; }', twins));
  // Standard type names are ordinary imports and can be shadowed by an alias.
  rows.push(...executions('import tower; import left.tools as i32; print(i32.helper());', twins));
  const files = [...twins, file('bad.tower', 'import tower; import left.tools as helper; fn helper(): i32 { return 0; }')];
  rows.push(run('import tower; import bad;', files));
  verify('alias_conflicts', rows);
});

test('declaration-only cycles permit mutually recursive functions through explicit imports', () => {
  const rows = [];
  const files = [
    file('a.tower', 'import tower; import b as b; fn even(n: i32): bool { var zero = n == 0; if zero { return true; } var next = n - 1; return b.odd(next); }'),
    file('b.tower', 'import tower; import a as a; fn odd(n: i32): bool { var zero = n == 0; if zero { return false; } var next = n - 1; return a.even(next); }'),
  ];
  rows.push(...executions('import tower; import a as a; print(a.even(8)); print(a.even(7));', files));
  files[1].text += '\nprint(1);';
  rows.push(run('import tower; import a;', files));
  files[1].text = 'import tower; import a; parse Extra = \'extra\';';
  rows.push(run('import tower; import a;', files));
  verify('cycles', rows);
});

test('rejected grammar cycles cannot publish unfinished dependency snapshots into the module cache', () => {
  const rows = [];
  configure([file('a.tower', "import tower; import b; parse ExtraA = 'a';"),
    file('b.tower', "import tower; import a; parse ExtraB = 'b';")]);
  for (const entry of ['a', 'b', 'a', 'b']) {
    const handle = compiler.compile(`import tower; import ${entry};`);
    try {
      rows.push(compiler.execute(handle, 0));
    } finally { compiler.destroyExecution(handle); }
  }
  verify('grammar_cycles', rows);
});

test('explicit foreign declarations coalesce and link to a matching Tower export', () => {
  const rows = [];
  const files = [
    file('api.tower', 'import tower; extern fn answer(): i32;'),
    file('other.tower', 'import tower; extern fn answer(): i32;'),
    file('implementation.tower', 'import tower; export fn answer(): i32 { return 42; }'),
  ];
  rows.push(...executions('import tower; import api; import other; import implementation; print(answer());', files));
  rows.push(...executions('import tower; import api; import other; import implementation; var value = answer(); print(value);', files));
  files[1].text = 'import tower; extern fn answer(): bool;';
  rows.push(run('import tower; import api; import other; import implementation;', files));
  verify('foreign', rows);
});

test('formatting preserves aliases, comments and escaped identifiers', () => {
  const rows = [];
  configure(twins);
  let source = 'import tower; import left . tools /* keep */ as `left.lib`; print(`left.lib`.helper());';
  for (let i = 0; i < 2; ++i) {
    const handle = compiler.create(source);
    try {
      const {end} = runToEnd(compiler, handle);
      const result = compiler.format(handle);
      rows.push({...end, hasError:result.error !== undefined, formatted:result.source, input:source});
      source = result.source;
    } finally { compiler.destroy(handle); }
  }
  rows.push(...executions(source, twins));
  verify('format_aliases', rows);
});

test('editing import grammar cannot silently discard the alias capture', () => {
  const rows = [];
  configure([]);
  const handle = compiler.create("import tower; parse ImportDeclaration = 'import' $name:ImportPath 'as' Identifier ';';");
  try {
    const {end} = runToEnd(compiler, handle);
    rows.push(end);
  } finally { compiler.destroy(handle); }
  verify('grammar_alias', rows);
});

function complete(source, files) {
  configure(files);
  const cursor = source.indexOf('|');
  source = source.replace('|', '');
  const result = compiler.complete(source, Buffer.byteLength(source.slice(0, cursor)));
  if (result.error !== undefined) throw new Error(result.error);
  return result.options.map(item => item.label);
}

test('completion offers only visible declarations and qualified members', () => {
  const rows = [];
  rows.push({labels:JSON.stringify(complete('import tower; import left.tools as left; lef|', twins))});
  rows.push({labels:JSON.stringify(complete('import tower; import left.tools as left; print(left.he|);', twins))});
  rows.push({labels:JSON.stringify(complete('import tower; import left.tools as left; var value: left.It|;', twins))});
  rows.push({labels:JSON.stringify(complete('import tower; import left.tools as left; he|', twins))});
  const files = [file('a.tower', 'import tower; import b; fn visible(): i32 { return hidden(); }'),
    file('b.tower', 'import tower; fn hidden(): i32 { return 1; }')];
  rows.push({labels:JSON.stringify(complete('import tower; import a; hid|', files))});
  files[1].text += ' fn hidden_generic(T: type): i32 { return 1; }';
  rows.push({labels:JSON.stringify(complete('import tower; import a; var value: i32 = hid|;', files))});
  verify('completions', rows);
});

test('colliding names round trip through compilable Foundation and raw/optimized LLVM', async () => {
  const rows = [];
  const source = 'import tower; import left.tools as left; import right.tools as right; fn `helper@left/tools.tower`(): i32 { return 9; } print(left.helper()); print(right.helper()); print(`helper@left/tools.tower`());';
  configure(twins);
  const handle = compiler.compile(source);
  let foundation;
  try {
    const result = compiler.foundation(handle);
    rows.push({hasError:result.error !== undefined});
    foundation = result.source;
  } finally { compiler.destroyExecution(handle); }
  rows.push(...executions(foundation, []));
  const second = compiler.compile(foundation);
  try { rows.push({foundation, replay:compiler.foundation(second).source}); }
  finally { compiler.destroyExecution(second); }
  const llvm = await loadLLVM(await read(process.env.TOWER_TEST_LLVM_WASM || 'build/browser-wasi-llvm/tower-llvm.wasm'), undefined, grammar.foundation,
    undefined, grammar.bedrock, {tower: grammar.tower, builtins: grammar});
  for (const optimize of [false, true]) {
    llvm.configureModules({entry:'main.tower', library:'.', files:[...libraries,...twins]});
    const result = llvm.compile(source, {optimize});
    if (result.status === 'error') throw new Error(result.error);
    rows.push({...await executeWasm(result), compiled:result.status});
  }
  verify('roundtrip', rows);
});

test('hover keeps original names and follows an alias to the correct declaration and documentation', () => {
  const rows = [];
  configure(twins);
  const source = 'import tower; import left.tools as left; import right.tools as right; print(left.helper()); print(right.helper());';
  const result = compiler.inspectDocument(source);
  rows.push({hasError:result.error !== undefined});
  const index = hoverIndex(source, result);
  for (const name of ['left', 'right']) {
    const entry = hoverAt(index, source.indexOf(name + '.helper') + name.length + 2);
    rows.push(entry);
  }
  verify('hover', rows);
});

test('module ownership and cyclic import components are released with programs and queries', () => {
  const rows = [];
  const cyclic = [file('a.tower', 'import tower; import b; fn helper(): i32 { return 1; }'),
    file('b.tower', 'import tower; import a; fn other(): i32 { return helper(); }')];
  const source = 'import tower; import left.tools as left; print(left.helper());';
  const exercise = () => {
    rows.push(...executions('import tower; import b; print(other());', cyclic));
    rows.push(...executions(source, twins));
    configure(twins);
    rows.push({hasError:compiler.inspectDocument(source).error !== undefined});
    rows.push({labels:JSON.stringify(complete('import tower; import left.tools as left; print(left.he|);', twins))});
  };
  for (let i = 0; i < 3; ++i) exercise();
  const nodes = compiler.exports.tw_live_nodes(), allocations = compiler.exports.tw_live_allocations();
  for (let i = 0; i < 20; ++i) exercise();
  rows.push({nodes, allocations, afterNodes:compiler.exports.tw_live_nodes(), afterAllocations:compiler.exports.tw_live_allocations()});
  verify('lifetimes', rows);
});
