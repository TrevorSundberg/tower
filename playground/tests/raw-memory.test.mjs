import { after, test } from 'node:test';
import {openObservations} from './browser_observations.mjs';
import {copyText} from './guest_text.mjs';
import { readFile } from 'node:fs/promises';
import { files, loadTower, loadLLVM, executeWasm } from './compiler-fixtures.mjs';
import { guestString, requireStatus, runSelectedTest } from './compiler_test_host.mjs';
import { originalDiagnostic } from '../src/foundation-source.mjs';
const read = p => readFile(new URL('../../' + p, import.meta.url));
const grammar = (await read('scaffolding/foundation.tower')).toString();
const bytes = process.env.TOWER_TEST_WASM ? undefined : await read('build/browser-wasi/tower.wasm');
let nativeWasm;
try { nativeWasm = await read('build/linking/native-compiled.wasm'); } catch (error) { if (error.code !== 'ENOENT') throw error; }
const directory = 'tests/raw_memory_cases/';
const cases = [
  ['Tower storage library: byte strings, arenas and rehashing maps', 'storage_imports'],
  ['growable buffer example', 'memory', 'examples/'],
  ['raw pointer integer round trip', 'pointer_round_trip'],
  ['null and void pointers', 'void_pointers'],
  ['bytes alias integer storage', 'byte_alias'],
  ['pointer offsets and subviews', 'pointer_offsets'],
  ['nested fixed arrays', 'nested_arrays'],
  ['arrays of pointers', 'pointer_array'],
  ['array struct fields', 'array_field'],
  ['allocate grow preserve free', 'grow_allocation'],
  ['reallocation zero and allocation failure', 'reallocate_zero'],
  ['allocation size overflow returns null', 'allocation_overflow'],
  ['copy permits overlap', 'overlapping_copy'],
  ['strings, escapes, terminator and UTF-8', 'utf8_string'],
  ['wide literals and wrapping', 'wide_wrapping'],
  ['wide arithmetic comparison and conversion', 'wide_arithmetic'],
  ['raw field offsets', 'field_offsets'],
];

// Callbacks borrow the observations only while the selected Tower test runs.
let sample;
const encoder = new TextEncoder();
const imports = {
  raw_bytes(context, file, stream, length) {
    const key = guestString(context, file) + '/' + guestString(context, stream);
    const bytes = sample.streams.get(key);
    if (!bytes) throw new Error('Missing raw memory observation ' + key);
    const address = context.allocate(bytes.length || 1);
    if (!address) throw new Error('Cannot allocate raw memory observation ' + key);
    const memory = context.memory();
    memory.set(bytes, address);
    if (context.pointerBytes !== 4) throw new Error('Expected four-byte assertion guest');
    new DataView(memory.buffer, memory.byteOffset, memory.byteLength).setUint32(Number(length), bytes.length, true);
    sample.streams.delete(key);
    return address;
  },
  raw_ir: context => copyText(context, sample.ir),
};
async function checkOutputs(stem, path, {outputs, formatted, round, ir}) {
  const entry = '.tower/' + path + stem;
  const companion = entry + '_test.tower';
  const [expected, testSource, reader] = await Promise.all([
    read('scaffolding/' + path + stem + '.expected'),
    read('scaffolding/' + path + stem + '_test.tower'),
    read('scaffolding/' + directory + 'browser_results.tower'),
  ]);
  const assertionFiles = [...subjectProject.files, {path:companion, text:testSource.toString()},
    {path:'.tower/' + directory + 'results.tower', text:reader.toString()}];
  const streams = new Map(Object.entries(outputs).map(([engine, output]) =>
    [stem + '.tower/' + engine, encoder.encode(output)]));
  streams.set(stem + '.expected/file', expected);
  for (const [name, value] of [['formatted', formatted], ['reparsed', round]]) {
    if (typeof value.source !== 'string' || !Array.isArray(value.types)) throw new Error('Missing Foundation reflection');
    streams.set(name + '/source', encoder.encode(value.source));
    streams.set(name + '/types', encoder.encode(JSON.stringify(value.types)));
  }
  sample = {ir, streams};
  try {
    // Select only this companion's inline test. Its owner has already executed.
    // Comparing the storage wrapper's full Foundation needs 34 execution slices.
    runSelectedTest(tower, companion, 1000, {files:assertionFiles, suffix:'_browser_test.tower'});
    if (streams.size) throw new Error('Unconsumed raw memory observations');
  } finally { sample = undefined; }
}
// The ordinary project also serves the foreign-host registrations below.
const subjectFiles = files.filter(({path}) => path.startsWith('.tower/library/')
  || ['.tower/tests/storage.tower', '.tower/tests/floating_foreign.tower',
    '.tower/tests/narrow_foreign.tower', '.tower/backend/text.tower'].includes(path));

const subjectProject = {entry:'input.tower', files:subjectFiles};
const tower = await loadTower(bytes, undefined, grammar, undefined, undefined, {imports});
after(() => tower.close());
tower.configureModules(subjectProject);
const llvm = await loadLLVM(process.env.TOWER_TEST_LLVM_WASM ? undefined : await read('build/browser-wasi-llvm/tower-llvm.wasm'), undefined, grammar);

function executeFixture(handle) {
  let result, output = '';
  // Expression normalization can exceed one bounded worker slice. Continue
  // through the existing execution API, preserving output from every slice.
  for (let slice = 0; slice < 20; ++slice) {
    result = tower.execute(handle, 100000); output += result.output;
    if (result.outputTruncated) throw new Error('Truncated guest output');
    if (result.status !== 'executing') break;
  }
  return {...result, output};
}
async function observeSource(source) {
  const handle = tower.compile(source);
  try {
    const graph = executeFixture(handle);
    requireStatus(graph, 'done');
    const fastHandle = tower.compile(source);
    let fast;
    try {
      tower.useFast(fastHandle);
      fast = executeFixture(fastHandle);
      requireStatus(fast, 'done');
    } finally { tower.destroyExecution(fastHandle); }
    const formatted = tower.foundation(handle);
    const rebuilt = tower.compileFoundation(formatted.source);
    let round;
    try { round = tower.foundation(rebuilt); }
    finally { tower.destroyExecution(rebuilt); }
    const compiled = llvm.compile(formatted.source);
    requireStatus(compiled, 'compiled');
    const wasm = originalDiagnostic(await executeWasm(compiled), formatted.spans, formatted.sourceMap);
    requireStatus(wasm, 'done');
    return {outputs:{Graph:graph.output, Fast:fast.output, LLVM:wasm.output}, formatted, round, ir:compiled.before};
  } finally { tower.destroyExecution(handle); }
}

async function runCase(stem, path = directory) {
  const entry = '.tower/' + path + stem + '.tower';
  try {
    tower.configureModules({entry});
    const source = (await read('scaffolding/' + path + stem + '.tower')).toString();
    await checkOutputs(stem, path, await observeSource(source));
  } finally { tower.configureModules(subjectProject); }
}
const observe = await openObservations();
const verify = (name, rows) => observe(directory + 'browser/' + name, rows);
for (const [name, stem, path] of cases) test('raw memory: ' + name, () => runCase(stem, path));

test('raw pointer printing exposes addresses without embedding display metadata', async () => {
  const source = 'import foundation; var value: i32 = 1; var p: i32* = &value; print(p);';
  const h = tower.compile(source);
  const rows = [];
  try { rows.push(tower.execute(h)); }
  finally { tower.destroyExecution(h); }
  const c = llvm.compile(source);
  requireStatus(c, 'compiled');
  rows.push(await executeWasm(c));
  verify('pointer', rows);
});

test('raw-memory semantic errors are diagnosed before execution', () => {
  const rows = [];
  for (const source of [
    'var a: i32[0];', 'var a: void[1];', 'var a: i32; a[0] = 1;',
    'var p: void* = null; var b: i32 = p[0];',
    'var p: i32* = alloc(void, 1);', 'var p: i32* = alloc(i32, -1);',
    'var p: i32*; free(1);', 'var p: u8* = alloc(u8, 1); copy(p, 1, 1);',
    'var p: i32* = null; var n: u64 = bits(u64, p);',
    'var a: u8 = 256;', 'var a: u64 = 18446744073709551616;', 'var a: i64 = -9223372036854775809;',
    "parse CoreCopy = 'broken'; broken", "parse CoreFree = 'broken'; broken",
  ]) {
    const h = tower.compile('import foundation; print(99); ' + source);
    try { rows.push(tower.execute(h)); }
    finally { tower.destroyExecution(h); }
  }
  verify('rejections', rows);
});

test('external host implementations receive scalar values and actual byte views', async () => {
  const imports = {
    add: (_ctx, a, b) => a + b,
    mutate: (ctx, pointer, count) => { const data = new DataView(ctx.memory().buffer, ctx.memory().byteOffset); for (let i=0;i<count;i++) data.setInt32(pointer+i*4, 20+i*2, true); },
    wide: (_ctx, value) => value + 1n,
  };
  imports.f32_add = imports.f64_add = imports.add;
  const rows = [];
  const calls = [];
  for (const name of ['i8_add', 'i16_add', 'u16_add']) {
    imports[name] = (ctx, a, b) => {
      calls.push([name, a, b]);
      return imports.add(ctx, a, b);
    };
  }
  const expected = (await read('scaffolding/tests/foreign_host_calls.expected')).toString();
  function checkHostCalls(result) {
    rows.push({...result, calls:JSON.stringify(calls), expected});
    calls.length = 0;
  }
  const source = (await read('scaffolding/tests/foreign_host_calls.tower')).toString();
  const interpreter = await loadTower(bytes, undefined, grammar, undefined, undefined, {imports});
  const h = interpreter.compile(source);
  try { checkHostCalls(interpreter.execute(h)); }
  finally { interpreter.destroyExecution(h); interpreter.close(); }
  const compiled = llvm.compile(source); requireStatus(compiled, 'compiled');
  checkHostCalls(await executeWasm(compiled, undefined, {imports}));
  let error = '';
  try { await executeWasm(compiled); } catch (failure) { error = failure.message; }
  rows.push({error});
  const missing = tower.compile(source);
  try { rows.push(tower.execute(missing)); } finally { tower.destroyExecution(missing); }
  verify('host_calls', rows);
});

async function linkedResult(compiled) {
  const result = await executeWasm(compiled);
  const module = await WebAssembly.compile(compiled.wasm);
  return {...result, exports:JSON.stringify(WebAssembly.Module.exports(module).map(x => x.name)),
    imports:JSON.stringify([...new Set(WebAssembly.Module.imports(module).map(x => x.module))])};
}

test('browser LLVM statically links a Tower foreign archive, including calls back into exported Tower', async () => {
  const library = await read('build/linking/wasm-fixture.a');
  const source = (await read('scaffolding/tests/linking.tower')).toString();
  const compiled = llvm.compile(source, {inputs: {'fixture.a': library}});
  requireStatus(compiled, 'compiled');
  const result = await linkedResult(compiled);
  const bad = llvm.compile(source, {inputs:{'broken.a':new Uint8Array([1,2,3])}});
  const recovery = llvm.compile('import foundation; print(42);');
  requireStatus(recovery, 'compiled');
  verify('archive', [result, bad, await executeWasm(recovery)]);
});

test('native compiler output also executes in the browser Wasm host', {skip: !nativeWasm}, async () => {
  verify('native_wasm', [await linkedResult({wasm:nativeWasm})]);
});

test('separately compiled Tower library objects link without duplicate entry points', async () => {
  const library = llvm.compile('import foundation; export fn multiply(a: i32, b: i32): i32 { var result: i32 = a * b; return result; }', {library:true});
  requireStatus(library, 'compiled');
  const program = llvm.compile('import foundation; extern fn multiply(a: i32, b: i32): i32; var result: i32 = multiply(6, 7); print(result);', {inputs:{'library.o':library.object}});
  requireStatus(program, 'compiled');
  const invalid = llvm.compile('import foundation; print(42);', {library:true});
  verify('objects', [library, await executeWasm(program), invalid]);
});

test('browser semantic compilation uses the selected target width, not the browser width', () => {
  const source = 'import foundation; var big: usize = 4294967296; var size: usize = sizeof(void*); print(size); print(big);';
  const rows = [];
  const handle = tower.compile(source, {pointerBytes:8});
  try {
    const result = tower.execute(handle);
    rows.push({...result, foundation:tower.foundation(handle).source});
  } finally { tower.destroyExecution(handle); }
  const narrow = tower.compile(source);
  try {
    const result = tower.execute(narrow);
    rows.push(result);
    verify('width', rows);
  } finally { tower.destroyExecution(narrow); }
});

test('array reflection and 64-bit interpreter foreign arguments retain target types', async () => {
  const rows = [];
  const handle = tower.compile('import foundation; var values: i32[3];');
  try {
    const type = tower.foundation(handle).types.find(type => type.kind === 'array');
    rows.push(type);
  } finally { tower.destroyExecution(handle); }
  const host = await loadTower(bytes, undefined, grammar, undefined, undefined, {imports:{identity: (ctx,value) => {
    rows.push({width:ctx.pointerBytes, value:String(value), type:typeof value}); return value;
  }}});
  const wide = host.compile('import foundation; extern fn identity(n: usize): usize; var n: usize = identity(4294967296); print(n);', {pointerBytes:8});
  try { rows.push(host.execute(wide)); verify('array', rows); } finally { host.destroyExecution(wide); host.close(); }
});

test('Wasm allocator reuses and coalesces split blocks', async () => {
  const compiled = llvm.compile(''); requireStatus(compiled, 'compiled');
  const {instance} = await WebAssembly.instantiate(compiled.wasm, {tower:{print(){},trap(){throw new Error('Unexpected allocator trap');}}});
  const {tower_allocate: allocate, tower_deallocate: free, memory} = instance.exports;
  const rows = [], initial = memory.buffer.byteLength;
  // Split a middle free block, then free its neighbours and request the merged
  // space repeatedly. Prepending a split block breaks the sorted free-list invariant.
  for (let i=0;i<64;i++) {
    const a = allocate(256*1024,1), b = allocate(512*1024,1), c = allocate(256*1024,1);
    free(b);
    const part = allocate(128*1024,1);
    free(a); free(c); free(part);
    const merged = allocate(1000*1024,1); free(merged);
    rows.push({a, b, c, part, merged});
  }
  rows.push({initial, final:memory.buffer.byteLength});
  verify('allocator', rows);
});
