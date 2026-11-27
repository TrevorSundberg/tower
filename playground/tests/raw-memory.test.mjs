import {test} from 'node:test';
import {readFileSync} from 'node:fs';
import {openObservations} from './browser_observations.mjs';
import {builtins, files, loadTower, executeWasm} from './compiler-fixtures.mjs';
import {compilationFields, fixtureSource, guestString, openLLVM, openTower} from './compiler_test_host.mjs';
import {executeSteps} from './language_engine_host.mjs';
import {originalDiagnostic} from '../src/foundation-source.mjs';

const directory = 'tests/raw_memory_cases/';
const browser = directory + 'browser/';
const read = path => readFileSync(new URL('../../' + path, import.meta.url));
const subjectFiles = files.filter(({path}) => path.startsWith('.tower/library/')
  || ['.tower/tests/storage.tower', '.tower/tests/floating_foreign.tower',
    '.tower/tests/floating_foreign_test.tower', '.tower/tests/narrow_foreign.tower', '.tower/backend/text.tower'].includes(path));
const subjectProject = {entry:'input.tower', files:subjectFiles};
const tower = await openTower();
tower.configureModules(subjectProject);
const llvm = await openLLVM();

function withHandle(host, handle, operation) {
  try { return operation(handle); }
  finally { host.destroyExecution(handle); }
}

function reflection(result) {
  return {source:result?.source, error:result?.error ?? '',
    types:Array.isArray(result?.types) ? JSON.stringify(result.types) : undefined};
}

// One selected companion owns the products, inputs and borrowed handles.
let state;
const source = (context, file) => fixtureSource('.tower/' + state.directory + guestString(context, file));
function compile(text, library = false) {
  state.compiled = llvm.compile(text, {library, inputs:state.inputs});
  state.inputs = {};
}
function product() {
  return {...state.compiled, ...compilationFields(state.compiled)};
}

function linkingFile(name) {
  if (!/^[\w.-]+$/.test(name)) throw new Error('Invalid linker input name ' + name);
  return read('build/linking/' + name);
}
function golden(path) {
  if (!/^(?:[\w]+\/)*[\w]+\.expected$/.test(path)) throw new Error('Invalid golden path ' + path);
  return read('scaffolding/' + path);
}

// These callbacks operate on the real foreign ABI, including the guest's
// byte view, signed narrow values and BigInt on the wide target.
function providers(name) {
  const calls = [], rows = [];
  const add = (_context, a, b) => a + b;
  const narrow = name => (_context, a, b) => {
    calls.push([name, a, b]);
    return a + b;
  };
  const sets = {
    '': {},
    host_calls: {add, f32_add:add, f64_add:add, wide:(_context, value) => value + 1n,
      i8_add:narrow('i8_add'), i16_add:narrow('i16_add'), u16_add:narrow('u16_add'),
      mutate(context, pointer, count) {
        const memory = context.memory();
        const view = new DataView(memory.buffer, memory.byteOffset, memory.byteLength);
        for (let i = 0; i < count; ++i) view.setInt32(pointer + i * 4, 20 + i * 2, true);
      }},
    identity: {identity(context, value) {
      rows.push({width:context.pointerBytes, value:String(value), type:typeof value});
      return value;
    }},
  };
  if (!Object.hasOwn(sets, name)) throw new Error('Unknown foreign providers ' + name);
  return {imports:sets[name], observe:result => [...rows, {...result, calls:JSON.stringify(calls), expected:state.expected}]};
}

const cases = [];
const check = await openObservations({
  raw_case(context, name, stem, path) {
    cases.push([guestString(context, name), guestString(context, stem), guestString(context, path)]);
  },
  raw_bytes(context, file, stream, length) {
    const route = guestString(context, file), field = guestString(context, stream);
    const value = field === 'file' ? golden(state.directory + route) : state.observations[route]?.[field];
    const bytes = typeof value === 'boolean' ? Buffer.from(JSON.stringify(value))
      : typeof value === 'string' ? Buffer.from(value) : value;
    if (!(bytes instanceof Uint8Array)) return 0;
    const address = context.allocate(bytes.length + 1);
    if (!address) throw new Error('Cannot allocate raw memory observation ' + field);
    const memory = context.memory();
    memory.set(bytes, address);
    memory[address + bytes.length] = 0;
    if (context.pointerBytes !== 4) throw new Error('Expected four-byte assertion guest');
    new DataView(memory.buffer, memory.byteOffset, memory.byteLength).setUint32(Number(length), bytes.length, true);
    return address;
  },
  raw_graph(context, file) {
    state.graph = tower.compile(source(context, file));
    state.observations.Graph = executeSteps(tower, state.graph, 100000, 20);
  },
  raw_fast(context, file) {
    withHandle(tower, tower.compile(source(context, file)), handle => {
      tower.useFast(handle);
      state.observations.Fast = executeSteps(tower, handle, 100000, 20);
    });
  },
  raw_foundation() {
    state.formatted = tower.foundation(state.graph);
    state.observations.formatted = reflection(state.formatted);
  },
  raw_reparse() {
    const handle = tower.compileFoundation(state.formatted.source);
    state.observations.reparsed = withHandle(tower, handle, h => reflection(tower.foundation(h)));
  },
  raw_compile(context, file, library) { compile(source(context, file), Boolean(library)); },
  raw_compile_text(context, text) { compile(guestString(context, text)); },
  raw_golden(context, file) { state.expected = golden(guestString(context, file)); },
  raw_archive(context, name, file) { state.inputs[guestString(context, name)] = linkingFile(guestString(context, file)); },
  raw_link_bytes(context, name, pointer, length) {
    state.inputs[guestString(context, name)] = context.memory().slice(pointer, pointer + length);
  },
  raw_link_object(context, name) {
    if (!state.compiled.object) throw new Error(state.compiled.error || 'Missing compiled object');
    state.inputs[guestString(context, name)] = state.compiled.object;
  },
  raw_optional_wasm(context, file) {
    const name = guestString(context, file);
    try { state.compiled = {wasm:linkingFile(name)}; }
    catch (error) {
      if (error.code !== 'ENOENT') throw error;
      state.skip = 'Missing optional ' + name;
      return false;
    }
    return true;
  },
  raw_allocate: (_context, size, align) => state.allocator.tower_allocate(size, align),
  raw_deallocate: (_context, pointer) => state.allocator.tower_deallocate(pointer),
  raw_memory_size: () => state.allocator.memory.buffer.byteLength,
}, {
  async raw_link_foundation() {
    const formatted = state.formatted;
    const compiled = llvm.compile(formatted.source);
    state.observations.compile = compilationFields(compiled);
    state.observations.ir = {before:compiled?.before};
    if (compiled?.wasm) {
      state.observations.LLVM = originalDiagnostic(await executeWasm(compiled), formatted.spans, formatted.sourceMap);
    }
    return [];
  },
  raw_interpret(context, file, width, foundation) {
    const handle = tower.compile(source(context, file), width ? {pointerBytes:width} : undefined);
    return withHandle(tower, handle, h => {
      const result = tower.execute(h);
      return [foundation ? {...result, foundation:tower.foundation(h).source} : result];
    });
  },
  raw_reflect(context, file, kind) {
    const selected = guestString(context, kind);
    return withHandle(tower, tower.compile(source(context, file)), h =>
      [tower.foundation(h).types.find(type => type.kind === selected)]);
  },
  async raw_interpret_registered(context, file, width, names) {
    const text = source(context, file);
    const {imports, observe} = providers(guestString(context, names));
    const bytes = process.env.TOWER_TEST_WASM ? undefined : read('build/browser-wasi/tower.wasm');
    const host = await loadTower(bytes, undefined, builtins.foundation, undefined, undefined, {imports});
    try {
      return withHandle(host, host.compile(text, width ? {pointerBytes:width} : undefined), h => observe(host.execute(h)));
    } finally { host.close(); }
  },
  raw_product: () => [product()],
  async raw_wasm(context, names) {
    const {imports, observe} = providers(guestString(context, names));
    const compiled = state.compiled;
    const result = compiled?.wasm && await executeWasm(compiled, undefined, {imports});
    return observe({...result, ...compilationFields(compiled)});
  },
  async raw_wasm_missing() {
    let error = '';
    try { await executeWasm(state.compiled); } catch (failure) { error = failure.message; }
    return [{error}];
  },
  async raw_linked_wasm() {
    const compiled = state.compiled;
    const result = await executeWasm(compiled);
    const module = await WebAssembly.compile(compiled.wasm);
    return [{...result, ...compilationFields(compiled),
      exports:JSON.stringify(WebAssembly.Module.exports(module).map(x => x.name)),
      imports:JSON.stringify([...new Set(WebAssembly.Module.imports(module).map(x => x.module))])}];
  },
  async raw_open_allocator() {
    const {instance} = await WebAssembly.instantiate(state.compiled.wasm, {
      tower:{print(){}, trap(){throw new Error('Unexpected allocator trap');}},
    });
    state.allocator = instance.exports;
    return [];
  },
}, 8192, files.map(file => file.path === '.tower/' + directory + 'results.tower'
  ? {...file, text:fixtureSource('.tower/' + directory + 'browser_results.tower')} : file));

async function run(entry, path = '', context) {
  state = {directory:path, observations:{}, inputs:{}};
  try {
    if (path) tower.configureModules({entry:'.tower/' + entry + '.tower'});
    await check(entry);
    if (state.skip) context.skip(state.skip);
  } finally {
    if (state.graph !== undefined) tower.destroyExecution(state.graph);
    tower.configureModules(subjectProject);
    state = undefined;
  }
}

check(browser + 'inventory', []);
for (const [name, stem, path] of cases) test('raw memory: ' + name, () => run(path + stem, path));

test('raw pointer printing exposes addresses without embedding display metadata',
  () => run(browser + 'pointer'));
test('raw-memory semantic errors are diagnosed before execution',
  () => run(browser + 'rejections'));
test('external host implementations receive scalar values and actual byte views',
  () => run(browser + 'host_calls'));
test('browser LLVM statically links a Tower foreign archive, including calls back into exported Tower',
  () => run(browser + 'archive'));
test('native compiler output also executes in the browser Wasm host',
  t => run(browser + 'native_wasm', '', t));
test('separately compiled Tower library objects link without duplicate entry points',
  () => run(browser + 'objects'));
test('browser semantic compilation uses the selected target width, not the browser width',
  () => run(browser + 'width'));
test('array reflection and 64-bit interpreter foreign arguments retain target types',
  () => run(browser + 'array'));
test('Wasm allocator reuses and coalesces split blocks',
  () => run(browser + 'allocator'));
