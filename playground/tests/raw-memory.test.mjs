import { after, test } from 'node:test';
import { readFile } from 'node:fs/promises';
import { files, loadTower, loadLLVM, executeWasm } from './compiler-fixtures.mjs';
import { guestString, runSelectedTest } from './compiler_test_host.mjs';
import { originalDiagnostic } from '../src/foundation-source.mjs';
import {moduleText} from './module_case_host.mjs';
import {observationSuite} from './node_observations.mjs';
const read = p => readFile(new URL('../../' + p, import.meta.url));
const grammar = (await read('scaffolding/foundation.tower')).toString();
const bytes = process.env.TOWER_TEST_WASM ? undefined : await read('build/browser-wasi/tower.wasm');
let nativeWasm;
try { nativeWasm = await read('build/linking/native-compiled.wasm'); } catch (error) { if (error.code !== 'ENOENT') throw error; }
const directory = 'tests/raw_memory_cases/';
const cases = [];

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
    if (context.pointerBytes !== 4) throw new Error('raw_bytes requires a wasm32 length pointer');
    new DataView(memory.buffer, memory.byteOffset, memory.byteLength).setUint32(Number(length), bytes.length, true);
    sample.streams.delete(key);
    return address;
  },
  raw_remaining:() => sample.streams.size,
  raw_source_type:(ctx, name) => moduleText(ctx, typeof sample.layouts[guestString(ctx, name)].source),
  raw_type_array:(ctx, name) => Array.isArray(sample.layouts[guestString(ctx, name)].types),
  raw_ir_contains: (context, text) => sample.ir.includes(guestString(context, text)),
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
    streams.set(name + '/source', encoder.encode(value.source));
    streams.set(name + '/types', encoder.encode(JSON.stringify(value.types)));
  }
  sample = {ir, streams, layouts:{formatted, reparsed:round}};
  try {
    // Select only this companion's inline test. Its owner has already executed.
    // Comparing the storage wrapper's full Foundation needs 34 execution slices.
    runSelectedTest(tower, companion, 40, {files:assertionFiles, suffix:'_browser_test.tower'});
  } finally { sample = undefined; }
}
// The ordinary project also serves the foreign-host registrations below.
const subjectFiles = files.filter(({path}) => path.startsWith('.tower/library/')
  || ['.tower/tests/storage.tower', '.tower/tests/floating_foreign.tower',
    '.tower/tests/floating_foreign_test.tower',
    '.tower/tests/narrow_foreign.tower', '.tower/backend/text.tower'].includes(path));

const subjectProject = {entry:'input.tower', files:subjectFiles};
const tower = await loadTower(bytes, undefined, grammar, undefined, undefined, {imports});
after(() => tower.close());
tower.configureModules(subjectProject);
const llvm = await loadLLVM(process.env.TOWER_TEST_LLVM_WASM ? undefined : await read('build/browser-wasi-llvm/tower-llvm.wasm'), undefined, grammar);

function executeFixture(handle) {
  let result, output = '', outputTruncated = false;
  // Expression normalization can exceed one bounded worker slice. Continue
  // through the existing execution API, preserving output from every slice.
  for (let slice = 0; slice < 20; ++slice) {
    result = tower.execute(handle, 100000); output += result.output;
    outputTruncated ||= result.outputTruncated;
    if (result.status !== 'executing') break;
  }
  return {...result, output, outputTruncated};
}
async function observeSource(source) {
  const handle = tower.compile(source);
  try {
    const graph = executeFixture(handle);
    await check('completed_execution', graph);
    const fastHandle = tower.compile(source);
    let fast;
    try {
      tower.useFast(fastHandle);
      fast = executeFixture(fastHandle);
      await check('completed_execution', fast);
    } finally { tower.destroyExecution(fastHandle); }
    const formatted = tower.foundation(handle);
    const rebuilt = tower.compileFoundation(formatted.source);
    let round;
    try { round = tower.foundation(rebuilt); }
    finally { tower.destroyExecution(rebuilt); }
    const compiled = llvm.compile(formatted.source);
    await check('compiled', compiled);
    const wasm = originalDiagnostic(await executeWasm(compiled), formatted.spans, formatted.sourceMap);
    await check('completed_execution', wasm);
    return {outputs:{Graph:graph.output, Fast:fast.output, LLVM:wasm.output}, formatted, round, ir:compiled.before};
  } finally { tower.destroyExecution(handle); }
}

async function runCase(stem, path) {
  const entry = '.tower/' + path + stem + '.tower';
  try {
    tower.configureModules({entry});
    const source = (await read('scaffolding/' + path + stem + '.tower')).toString();
    await checkOutputs(stem, path, await observeSource(source));
  } finally { tower.configureModules(subjectProject); }
}

let allocator, linkedModule;
const check = observationSuite(observe => ({
  raw_case(ctx, name, stem, path) { cases.push([name, stem, path].map(ptr => guestString(ctx, ptr))); },
  run_after_print(ctx, statement) {
    const h = tower.compile('import foundation; print(99); ' + guestString(ctx, statement));
    try { observe(tower.execute(h)); }
    finally { tower.destroyExecution(h); }
  },
  module_member(ctx, exportsTable, index) {
    const table = exportsTable ? linkedModule.exports : linkedModule.imports;
    return moduleText(ctx, exportsTable ? table[index].name : table[index].module);
  },
  allocator_size:() => allocator.memory.buffer.byteLength,
  allocator_take:(_ctx, size) => allocator.tower_allocate(size, 1),
  allocator_free:(_ctx, pointer) => allocator.tower_deallocate(pointer),
}));

await check('raw_inventory');
for (const [name, stem, path] of cases) test('raw memory: ' + name, () => runCase(stem, path));

test('raw pointer printing exposes addresses without embedding display metadata', async () => {
  const source = 'import foundation; var value: i32 = 1; var p: i32* = &value; print(p);';
  const h = tower.compile(source);
  try { await check('pointer_text', tower.execute(h)); }
  finally { tower.destroyExecution(h); }
  const compiled = llvm.compile(source);
  await check('compiled', compiled);
  await check('pointer_text', await executeWasm(compiled));
});

test('raw-memory semantic errors are diagnosed before execution', () => check('raw_rejections'));

test('external host implementations receive scalar values and actual byte views', async () => {
  const imports = {
    add: (_ctx, a, b) => a + b,
    mutate: (ctx, pointer, count) => { const data = new DataView(ctx.memory().buffer, ctx.memory().byteOffset); for (let i=0;i<count;i++) data.setInt32(pointer+i*4, 20+i*2, true); },
    wide: (_ctx, value) => value + 1n,
  };
  imports.f32_add = imports.f64_add = imports.add;
  const calls = [];
  for (const name of ['i8_add', 'i16_add', 'u16_add']) {
    imports[name] = (ctx, a, b) => {
      calls.push({name, a, b});
      return imports.add(ctx, a, b);
    };
  }
  const golden = (await read('scaffolding/tests/foreign_host_calls.expected')).toString();
  const source = (await read('scaffolding/tests/foreign_host_calls.tower')).toString();
  const interpreter = await loadTower(bytes, undefined, grammar, undefined, undefined, {imports});
  const h = interpreter.compile(source);
  try { await check('foreign_calls', {...interpreter.execute(h), calls, golden}); }
  finally { interpreter.destroyExecution(h); interpreter.close(); }
  calls.length = 0;
  const compiled = llvm.compile(source);
  await check('compiled', compiled);
  await check('foreign_calls', {...await executeWasm(compiled, undefined, {imports}), calls, golden});
  let error;
  try { await executeWasm(compiled); } catch (failure) { error = failure.message; }
  const missing = tower.compile(source);
  try { await check('missing_host', {wasm:error, graph:tower.execute(missing).error}); }
  finally { tower.destroyExecution(missing); }
});

async function checkLinked(compiled) {
  const result = await executeWasm(compiled);
  const module = await WebAssembly.compile(compiled.wasm);
  linkedModule = {exports:WebAssembly.Module.exports(module), imports:WebAssembly.Module.imports(module)};
  try { await check('linked_wasm', {...result, ...linkedModule}); }
  finally { linkedModule = undefined; }
}

test('browser LLVM statically links a Tower foreign archive, including calls back into exported Tower', async () => {
  const library = await read('build/linking/wasm-fixture.a');
  const source = (await read('scaffolding/tests/linking.tower')).toString();
  const compiled = llvm.compile(source, {inputs: {'fixture.a': library}});
  await check('compiled', compiled);
  await checkLinked(compiled);
  const bad = llvm.compile(source, {inputs:{'broken.a':new Uint8Array([1,2,3])}});
  await check('link_failure', bad);
  const recovery = llvm.compile('import foundation; print(42);');
  await check('compiled', recovery);
  await check('linked_product', await executeWasm(recovery));
});

test('native compiler output also executes in the browser Wasm host', {skip: !nativeWasm}, () => checkLinked({wasm:nativeWasm}));

test('separately compiled Tower library objects link without duplicate entry points', async () => {
  const library = llvm.compile('import foundation; export fn multiply(a: i32, b: i32): i32 { var result: i32 = a * b; return result; }', {library:true});
  await check('library_object', library);
  const program = llvm.compile('import foundation; extern fn multiply(a: i32, b: i32): i32; var result: i32 = multiply(6, 7); print(result);', {inputs:{'library.o':library.object}});
  await check('compiled', program);
  await check('linked_product', await executeWasm(program));
  const invalid = llvm.compile('import foundation; print(42);', {library:true}); await check('library_statements', invalid);
});

test('browser semantic compilation uses the selected target width, not the browser width', async () => {
  const source = 'import foundation; var big: usize = 4294967296; var size: usize = sizeof(void*); print(size); print(big);';
  const handle = tower.compile(source, {pointerBytes:8});
  try {
    const result = tower.execute(handle);
    await check('target_wide', {...result, canonical:tower.foundation(handle).source});
  } finally { tower.destroyExecution(handle); }
  const narrow = tower.compile(source);
  try {
    const result = tower.execute(narrow);
    await check('target_narrow', result);
  } finally { tower.destroyExecution(narrow); }
});

test('array reflection and 64-bit interpreter foreign arguments retain target types', async () => {
  const handle = tower.compile('import foundation; var values: i32[3];');
  try {
    const type = tower.foundation(handle).types.find(type => type.kind === 'array');
    await check('reflected_array', type);
  } finally { tower.destroyExecution(handle); }
  const calls = [];
  const host = await loadTower(bytes, undefined, grammar, undefined, undefined, {imports:{identity(ctx, value) {
    calls.push({width:ctx.pointerBytes, value:String(value), type:typeof value});
    return value;
  }}});
  const wide = host.compile('import foundation; extern fn identity(n: usize): usize; var n: usize = identity(4294967296); print(n);', {pointerBytes:8});
  try { await check('wide_foreign', {...host.execute(wide), calls}); }
  finally { host.destroyExecution(wide); host.close(); }
});

test('Wasm allocator reuses and coalesces split blocks', async () => {
  const compiled = llvm.compile('');
  await check('compiled', compiled);
  const {instance} = await WebAssembly.instantiate(compiled.wasm, {tower:{print(){}, trap(){throw new Error('unexpected trap');}}});
  allocator = instance.exports;
  try { await check('allocator'); }
  finally { allocator = undefined; }
});
