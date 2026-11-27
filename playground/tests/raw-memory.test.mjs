import { after, test } from 'node:test';
import {openObservations} from './browser_observations.mjs';
import { readFile } from 'node:fs/promises';
import { files, loadTower, loadLLVM, executeWasm } from './compiler-fixtures.mjs';
import { fixtureSource, guestString, runStandaloneTest } from './compiler_test_host.mjs';
import { originalDiagnostic } from '../src/foundation-source.mjs';
const read = p => readFile(new URL('../../' + p, import.meta.url));
const grammar = (await read('scaffolding/foundation.tower')).toString();
const bytes = process.env.TOWER_TEST_WASM ? undefined : await read('build/browser-wasi/tower.wasm');
let nativeWasm;
try { nativeWasm = await read('build/linking/native-compiled.wasm'); } catch (error) { if (error.code !== 'ENOENT') throw error; }
const directory = 'tests/raw_memory_cases/';
const input = name => fixtureSource('.tower/' + directory + 'browser/inputs/' + name + '.tower');

// Callbacks borrow the observations only while the selected Tower test runs.
let sample;
const imports = {
  raw_bytes(context, file, stream, length) {
    const route = guestString(context, file), field = guestString(context, stream);
    const value = sample[route]?.[field];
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
};
async function checkOutputs(stem, path, observations) {
  const entry = '.tower/' + path + stem;
  const companion = entry + '_test.tower';
  const expected = await read('scaffolding/' + path + stem + '.expected');
  const assertionFiles = [...subjectProject.files, {path:companion, text:fixtureSource(companion)},
    {path:'.tower/' + directory + 'results.tower', text:fixtureSource('.tower/' + directory + 'browser_results.tower')}];
  sample = {...observations, [stem + '.expected']:{file:expected},
    [stem + '.tower']:{Graph:observations.Graph?.output, Fast:observations.Fast?.output, LLVM:observations.LLVM?.output}};
  try {
    // Select only this companion's inline test. Its owner has already executed.
    // Comparing the storage wrapper's full Foundation needs 34 execution slices.
    runStandaloneTest(tower, companion, 1000, {files:assertionFiles});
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
  let result, output = '', outputTruncated = false;
  // Expression normalization can exceed one bounded worker slice. Continue
  // through the existing execution API, preserving output from every slice.
  for (let slice = 0; slice < 20; ++slice) {
    result = tower.execute(handle, 100000);
    if (typeof result.output !== 'string') output = undefined;
    else if (output !== undefined) output += result.output;
    if (outputTruncated === false) outputTruncated = result.outputTruncated;
    if (result.status !== 'executing') break;
  }
  return {...result, output, outputTruncated};
}
function compilation(result) {
  return {compilation:result?.status, compileTruncated:result?.outputTruncated ?? false};
}

async function runWasm(compiled, options) {
  const result = compiled?.wasm && await executeWasm(compiled, undefined, options);
  return {...result, ...compilation(compiled)};
}

async function observeSource(source) {
  const handle = tower.compile(source);
  try {
    const graph = executeFixture(handle);
    const fastHandle = tower.compile(source);
    let fast;
    try {
      tower.useFast(fastHandle);
      fast = executeFixture(fastHandle);
    } finally { tower.destroyExecution(fastHandle); }
    const formatted = tower.foundation(handle);
    let round, compiled, wasm;
    if (typeof formatted?.source === 'string') {
      const rebuilt = tower.compileFoundation(formatted.source);
      try { round = tower.foundation(rebuilt); }
      finally { tower.destroyExecution(rebuilt); }
      compiled = llvm.compile(formatted.source);
      if (compiled?.wasm) wasm = originalDiagnostic(await executeWasm(compiled), formatted.spans, formatted.sourceMap);
    }
    const reflection = result => ({source:result?.source, error:result?.error ?? '',
      types:Array.isArray(result?.types) ? JSON.stringify(result.types) : undefined});
    return {Graph:graph, Fast:fast, LLVM:wasm, compile:compilation(compiled), ir:{before:compiled?.before},
      formatted:reflection(formatted), reparsed:reflection(round)};
  } finally { tower.destroyExecution(handle); }
}

async function runCase(stem, path = directory) {
  const entry = '.tower/' + path + stem + '.tower';
  try {
    tower.configureModules({entry});
    await checkOutputs(stem, path, await observeSource(fixtureSource(entry)));
  } finally { tower.configureModules(subjectProject); }
}
const cases = [];
const observe = await openObservations({
  raw_case(context, name, stem, path) {
    cases.push([guestString(context, name), guestString(context, stem), guestString(context, path)]);
  },
});
const verify = (name, rows) => observe(directory + 'browser/' + name, rows);
verify('inventory', []);
for (const [name, stem, path] of cases) test('raw memory: ' + name, () => runCase(stem, path));

test('raw pointer printing exposes addresses without embedding display metadata', async () => {
  const source = input('print_pointer');
  const h = tower.compile(source);
  const rows = [];
  try { rows.push(tower.execute(h)); }
  finally { tower.destroyExecution(h); }
  const c = llvm.compile(source);
  rows.push(await runWasm(c));
  verify('pointer', rows);
});

test('raw-memory semantic errors are diagnosed before execution', () => {
  const rows = [];
  for (const {text} of files.filter(file => file.path.startsWith('.tower/' + directory + 'browser/inputs/invalid/'))) {
    const h = tower.compile(text);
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
  const expected = await read('scaffolding/tests/foreign_host_calls.expected');
  function checkHostCalls(result) {
    rows.push({...result, calls:JSON.stringify(calls), expected});
    calls.length = 0;
  }
  const source = fixtureSource('.tower/tests/foreign_host_calls.tower');
  const interpreter = await loadTower(bytes, undefined, grammar, undefined, undefined, {imports});
  const h = interpreter.compile(source);
  try { checkHostCalls(interpreter.execute(h)); }
  finally { interpreter.destroyExecution(h); interpreter.close(); }
  const compiled = llvm.compile(source);
  checkHostCalls(await runWasm(compiled, {imports}));
  let error = '';
  try { if (compiled?.wasm) await executeWasm(compiled); } catch (failure) { error = failure.message; }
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
  const source = fixtureSource('.tower/tests/linking.tower');
  const compiled = llvm.compile(source, {inputs: {'fixture.a': library}});
  const result = compiled?.wasm && await linkedResult(compiled);
  const bad = llvm.compile(source, {inputs:{'broken.a':new Uint8Array([1,2,3])}});
  const recovery = llvm.compile(input('print_answer'));
  verify('archive', [{...result, ...compilation(compiled)}, bad, await runWasm(recovery)]);
});

test('native compiler output also executes in the browser Wasm host', {skip: !nativeWasm}, async () => {
  verify('native_wasm', [await linkedResult({wasm:nativeWasm})]);
});

test('separately compiled Tower library objects link without duplicate entry points', async () => {
  const library = llvm.compile(input('multiply_library'), {library:true});
  const program = library?.object && llvm.compile(input('multiply_caller'), {inputs:{'library.o':library.object}});
  const invalid = llvm.compile(input('print_answer'), {library:true});
  verify('objects', [{...library, ...compilation(library)}, await runWasm(program), invalid]);
});

test('browser semantic compilation uses the selected target width, not the browser width', () => {
  const source = input('target_width');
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
  const handle = tower.compile(input('reflect_array'));
  try {
    const type = tower.foundation(handle).types.find(type => type.kind === 'array');
    rows.push(type);
  } finally { tower.destroyExecution(handle); }
  const host = await loadTower(bytes, undefined, grammar, undefined, undefined, {imports:{identity: (ctx,value) => {
    rows.push({width:ctx.pointerBytes, value:String(value), type:typeof value}); return value;
  }}});
  const wide = host.compile(input('foreign_identity'), {pointerBytes:8});
  try { rows.push(host.execute(wide)); verify('array', rows); } finally { host.destroyExecution(wide); host.close(); }
});

test('Wasm allocator reuses and coalesces split blocks', async () => {
  const compiled = llvm.compile('');
  const rows = [compilation(compiled)];
  if (!compiled?.wasm) return verify('allocator', rows);
  const {instance} = await WebAssembly.instantiate(compiled.wasm, {tower:{print(){},trap(){throw new Error('Unexpected allocator trap');}}});
  const {tower_allocate: allocate, tower_deallocate: free, memory} = instance.exports;
  const initial = memory.buffer.byteLength;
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
