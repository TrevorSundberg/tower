import {test} from 'node:test';
import {openObservations} from './browser_observations.mjs';
import {writeFile, mkdir} from 'node:fs/promises';
import {executeWasm, files, generatedSource} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openLLVM, openTower, runSelectedTest} from './compiler_test_host.mjs';
import {requireCount} from './selected_test.mjs';

const verify = await openObservations();
const project = {entry:'input.tower'};
let observations;
let selectedBackend;
const encoder = new TextEncoder();
const tower = await openTower({project, imports: {
 observed_text(context, name) {
  const key = guestString(context, name);
  const value = observations[key];
  if (typeof value !== 'string' || value.includes('\0')) throw new Error('Invalid text observation: ' + key);
  const bytes = encoder.encode(value + '\0');
  const pointer = context.allocate(bytes.length);
  if (!pointer) throw new Error('Cannot allocate observation: ' + key);
  context.memory().set(bytes, pointer);
  return pointer;
 },
 compiletime_is_llvm() { return selectedBackend.engine === 'LLVM'; },
 select_compiletime_run(_context, index) {
  requireCount(Number(index), selectedBackend.consumed, 'Compile-time observation index');
  observations = selectedBackend.runs[Number(index)];
  selectedBackend.consumed++;
  return observations.pointerBytes;
 },
}});
let llvm;
async function llvmHost() {
 return llvm ??= await openLLVM();
}
const stress = {};
async function stressSource(name) {
 return stress[name] ??= await generatedSource(tower, `scaffolding/tests/stress/${name}.tower`);
}

function observeExecution(source, pointerBytes, fast) {
 const handle = tower.compile(source, {pointerBytes});
 try {
  if (fast) tower.useFast(handle);
  let result, output = '', truncated = false;
  do {
   result = tower.execute(handle, 100000);
   truncated ||= !!result.outputTruncated;
   output += result.output;
  } while (result.status === 'executing');
  return {status:result.status, truncated:String(truncated), output, canonical:tower.foundation(handle).source};
 } finally { tower.destroyExecution(handle); }
}


// Only the assertion session binds the browser implementation of the result
// reader. Ordinary source, Foundation replay and native discovery keep their inputs.
const readerPath = '.tower/tests/compiletime_results.tower';
const browserReader = fixtureSource('.tower/tests/compiletime_browser/profile.tower');
const assertionFiles = files.map(file => file.path === readerPath ? {...file, text:browserReader} : file);
// Comparing both complete body_continuation texts took 217 chunks of 100,000 steps.
const compiletimeCheckChunks = 300;

function checkObserved(entry, values, backend) {
 try {
  observations = values;
  selectedBackend = backend && {...backend, consumed:0};
  runSelectedTest(tower, entry, backend ? compiletimeCheckChunks : undefined,
   backend ? {files:assertionFiles} : {suffix:'_browser_test.tower'});
  if (backend) requireCount(selectedBackend.consumed, backend.runs.length, entry + ' observations consumed');
 } finally {
  observations = undefined;
  selectedBackend = undefined;
  tower.configureModules(backend ? {...project, files} : project);
 }
}

function checkGenericBody(name, values) {
 checkObserved(`.tower/tests/generic_body_browser/${name}_test.tower`, values);
}

async function observeLLVM(source) {
 const built = (await llvmHost()).compile(source);
 const row = {compilation:built.status, 'compiler error':built.error ?? ''};
 if (built.status === 'compiled') {
  const run = await executeWasm(built);
  Object.assign(row, {status:run.status, error:run.error, output:run.output, truncated:String(run.outputTruncated)});
 }
 return row;
}

const lazyBody = fixtureSource('.tower/tests/generic_body_lazy.tower');
const demandedBody = fixtureSource('.tower/tests/semantic_invalid/generic_body_demanded.tower');

test('signature-only generic queries do not clone unused body descendants (portable)', () => {
 for (const width of [4, 8]) {
  const graph = observeExecution(lazyBody, width, false);
  const fast = observeExecution(lazyBody, width, true);
  const round = observeExecution(graph.canonical, width, true);
  checkGenericBody('lazy_portable', {
   'graph status':graph.status, 'fast status':fast.status, 'round-trip status':round.status,
   'graph truncated':graph.truncated, 'fast truncated':fast.truncated, 'round-trip truncated':round.truncated,
   'graph output':graph.output, 'fast output':fast.output, 'round-trip output':round.output,
   'graph Foundation':graph.canonical, 'fast Foundation':fast.canonical, 'round-trip Foundation':round.canonical,
  });
 }
});
test('signature-only generic queries do not clone unused body descendants (LLVM)', async () => {
 checkGenericBody('lazy_llvm', await observeLLVM(lazyBody));
});

test('demanded generic body copies retain the node budget and reject execution (portable)', () => {
 for (const width of [4, 8]) {
  const handle = tower.compile(demandedBody, {pointerBytes:width});
  let result;
  try { result = tower.execute(handle); }
  finally { tower.destroyExecution(handle); }
  checkGenericBody('demanded_portable', {...result, truncated:String(!!result.outputTruncated)});
 }
});
test('demanded generic body copies retain the node budget and reject execution (LLVM)', async () => {
 checkGenericBody('demanded_llvm', (await llvmHost()).compile(demandedBody));
});

for (const name of ['decltype', 'decltype_expressions', 'declaration_continuations', 'declaration_inference', 'declaration_operands', 'enum_expressions', 'decltype_headers', 'decltype_layout', 'decltype_generic_headers', 'decltype_type_fields', 'decltype_aggregate', 'decltype_lazy_body', 'body_continuation', 'comptime', 'comptime_flow', 'comptime_capture_values']) {
 const file = name + '.tower', entry = '.tower/tests/' + file;
 // These two generic owners emit empty test bodies under paired discovery on the release reactor.
 const paired = name !== 'decltype_lazy_body' && name !== 'decltype_type_fields';
 const companion = `.tower/tests/${name}_${paired ? 'test' : 'browser'}.tower`;
 const source = fixtureSource(entry);
 test(`${name} preserves types and behavior through Foundation and interpreters (portable)`, () => {
  tower.configureModules({entry});
  const runs = [];
  for (const width of [4, 8]) {
   const graph = observeExecution(source, width, false);
   const fast = observeExecution(graph.canonical, width, true);
   runs.push({pointerBytes:width, 'source file':file, 'graph output':graph.output,
    'graph status':graph.status, 'fast status':fast.status, 'graph truncated':graph.truncated, 'fast truncated':fast.truncated,
    'graph Foundation':graph.canonical, 'fast output':fast.output, 'fast Foundation':fast.canonical});
  }
  checkObserved(companion, undefined, {engine:'portable', runs});
 });
 test(`${name} preserves types and behavior through Foundation and LLVM (LLVM)`, async () => {
  const llvm = await llvmHost();
  tower.configureModules({entry});
  llvm.configureModules({entry});
  // Foundation layout constants belong to the target that produced them.
  // The portable registration above retains both 32- and 64-bit coverage.
  const target = 'wasm32-unknown-unknown', canonicalPointerBytes = 4;
  const artifacts = process.env.TOWER_TEST_ARTIFACTS;
  if (artifacts) await mkdir(artifacts, {recursive:true});
  const phase = message => {
   if (process.env.TOWER_TEST_PHASES) console.error(`${name}: ${message}`);
  };
  phase(`Graph canonical begin pointerBytes=${canonicalPointerBytes}`);
  const {output, canonical, status, truncated} = observeExecution(source, canonicalPointerBytes, false);
  const run = {pointerBytes:canonicalPointerBytes, 'source file':file, 'graph output':output, 'graph Foundation':canonical,
    'graph status':status, 'graph truncated':truncated};
  phase(`Graph canonical done output=${JSON.stringify(output)}`);
  for (const [kind, input] of [['source', source], ['canonical', canonical]]) {
   const label = `${name} ${kind} -> ${target} (canonical pointerBytes=${canonicalPointerBytes})`;
   const path = artifacts && `${artifacts}/${name}.${kind}`;
   if (path) await writeFile(`${path}.tower`, input);
   phase(`${label}: compile begin`);
   const result = llvm.compile(input, {target});
   if (path) await writeFile(`${path}.compile.json`, JSON.stringify({target, canonicalPointerBytes,
    status:result.status, error:result.error, errorOffset:result.errorOffset}));
   phase(`${label}: compile ${result.status}`);
   run[`LLVM ${kind} compilation`] = result.status;
   if (result.status !== 'compiled') {
    run['compiler error'] = label + ': ' + (result.error || result.status);
    break;
   }
   if (path) await writeFile(`${path}.wasm`, result.wasm);
   const executed = await executeWasm(result);
   if (path) await writeFile(`${path}.execution.json`, JSON.stringify(executed));
   phase(`${label}: execute ${executed.status} output=${JSON.stringify(executed.output)}`);
   run[`LLVM ${kind} status`] = executed.status;
   run[`LLVM ${kind} error`] = executed.error;
   run[`LLVM ${kind} truncated`] = String(executed.outputTruncated);
   run[`LLVM ${kind} output`] = executed.output;
  }
  checkObserved(companion, undefined, {engine:'LLVM', runs:[run]});
 });
}

import {checkStageRejection} from './stage_rejection_host.mjs';

for (const name of [
 'decltype_cycle', 'decltype_header_cycle', 'decltype_parameter_cycle', 'decltype_parameter_field_cycle',
 'decltype_field_cycle', 'decltype_generic_header_cycle', 'decltype_layout_cycle', 'decltype_type_field_cycle',
 'decltype_aggregate_operator', 'aggregate_inferred_copy', 'decltype_body_runtime', 'decltype_body_comptime',
 'decltype_unknown', 'comptime_cycle', 'comptime_defer_cycle', 'comptime_return', 'comptime_output',
 'comptime_uninitialized', 'comptime_dead_pointer', 'comptime_fuel', 'comptime_generic_selected',
 'inference_alias_invalid', 'declaration_index_cycle', 'declaration_index_type',
]) {
 for (const backend of ['portable', 'LLVM']) {
  test(`${name} reports its stage dependency or execution error (${backend})`, async () => {
   const host = backend === 'portable' ? tower : await llvmHost();
   await checkStageRejection(host, project, name, backend);
  });
 }
}

async function canonicalChain(name) {
 const handle = tower.compile(await stressSource(name));
 try { return tower.foundation(handle); }
 finally { tower.destroyExecution(handle); }
}

test('forward declaration queries resolve long annotated and inferred chains without recursive inference (portable)', async () => {
 const rows = [];
 for (const name of ['annotated', 'inferred', 'annotated_operators', 'inferred_operators']) rows.push(await canonicalChain(name));
 verify('tests/compiletime_browser/forward_chains', rows);
});

test('inferred generic call arguments retain forward declaration dependencies and cycle diagnostics (portable)', async () => {
 const rows = [];
 for (const name of ['generic_inferred', 'generic_explicit']) rows.push(await canonicalChain(name));
 const handle = tower.compile(fixtureSource('.tower/tests/semantic_invalid/inference_generic_cycle.tower'));
 try { rows.push(tower.execute(handle)); }
 finally { tower.destroyExecution(handle); }
 verify('tests/compiletime_browser/cycle', rows);
});

test('parameterized fields await long forward type chains without recursive checking (portable)', async () => {
 const source = await stressSource('type_fields'), rows = [];
 for (const width of [4,8]) for (const fast of [false,true]) rows.push(observeExecution(source, width, fast));
 verify('tests/compiletime_browser/type_fields', rows);
});

test('parameterized fields await long forward type chains without recursive checking (LLVM)', async () => {
 const row = await observeLLVM(await stressSource('type_fields'));
 checkObserved('.tower/tests/compiletime_browser/type_fields_llvm_test.tower', row);
});
