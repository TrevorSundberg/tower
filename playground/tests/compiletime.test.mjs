import {test} from 'node:test';
import {openObservations} from './browser_observations.mjs';
import {writeFile, mkdir} from 'node:fs/promises';
import {executeWasm, files} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openLLVM, openTower, runSelectedTest} from './compiler_test_host.mjs';
import {requireCount, selectedTestSteps} from './selected_test.mjs';
import {engineSession} from './engine_result.mjs';
import {engineSuite} from './engine_case_host.mjs';
import {checkStageRejection} from './stage_rejection_host.mjs';

const widths = [];
let active;
const driver = 'tests/compiletime_browser/positive';
const verify = await openObservations({
 engine_case(context, title, engine, suite) {
  const label = guestString(context, title), backend = guestString(context, engine), entry = guestString(context, suite);
  test(`${label} (${backend})`, () => checkEngine(entry));
 },
 program_case(context, name, source, title, engine, companion, discovery) {
  const program = guestString(context, name), label = guestString(context, title), backend = guestString(context, engine);
  const suffix = guestString(context, companion), selection = guestString(context, discovery);
  const file = guestString(context, source) + '.tower';
  test(`${program} ${label} (${backend})`, () => runProgram(program, file, backend, suffix, selection));
 },
 rejection_width(context, bytes, target) {
  widths.push({bytes, target:guestString(context, target)});
 },
 rejection_case(context, name, title, engine) {
  const program = guestString(context, name), label = guestString(context, title), backend = guestString(context, engine);
  test(`${program} ${label} (${backend})`, async () => {
   const host = backend === 'LLVM' ? await llvmHost() : tower;
   await checkStageRejection(host, project, program, backend, widths);
  });
 },
 running_llvm:() => !!active.llvm,
 graph_source(_context, pointerBytes) {
  phase(`Graph canonical begin pointerBytes=${pointerBytes}`);
  const graph = observeExecution(active.source, pointerBytes, false);
  active.runs.push({pointerBytes, 'source file':active.file, 'graph output':graph.output,
   'graph Foundation':graph.canonical, 'graph status':graph.status, 'graph truncated':graph.truncated});
  phase(`Graph canonical done output=${JSON.stringify(graph.output)}`);
 },
 fast_canonical() {
  const row = active.runs.at(-1);
  const fast = observeExecution(row['graph Foundation'], row.pointerBytes, true);
  Object.assign(row, {'fast output':fast.output, 'fast Foundation':fast.canonical,
   'fast status':fast.status, 'fast truncated':fast.truncated});
  phase(`Fast canonical done output=${JSON.stringify(fast.output)}`);
 },
}, {
 emit_wasm:(context, canonical, target) => emitWasm(canonical, guestString(context, target)),
});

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
function compiletimeCases(directory, imports, settle) {
 const checker = openTower({threads:{capacity:1}, imports});
 const inputs = [...files, {...engineSession, path:'.tower/' + directory + '/' + engineSession.path}];
 return async (name, chunks) => {
  const entry = '.tower/tests/' + name + '_test.tower';
  const options = {files:inputs, suffix:'_companion.tower'};
  for (const _ of selectedTestSteps(await checker, entry, chunks, options, 8192)) await settle();
 };
}
const checkEngine = await engineSuite(compiletimeCases, {subject:tower, loadLLVM:llvmHost});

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

function checkObserved(entry, suffix, engine, runs) {
 try {
  selectedBackend = {engine, runs, consumed:0};
  runSelectedTest(tower, entry, compiletimeCheckChunks, {files:assertionFiles, suffix});
  requireCount(selectedBackend.consumed, runs.length, entry + ' observations consumed');
  phase(`${entry} (${suffix}, ${engine}) consumed ${selectedBackend.consumed} observations`);
 } finally {
  observations = undefined;
  selectedBackend = undefined;
  tower.configureModules({...project, files});
 }
}

function phase(message) {
 if (process.env.TOWER_TEST_PHASES) console.error(`${active.name}: ${message}`);
}

async function emitWasm(canonical, target) {
 const {name, llvm, runs, source} = active;
 const row = runs.at(-1), canonicalPointerBytes = row.pointerBytes;
 const kind = canonical ? 'canonical' : 'source';
 const input = canonical ? row['graph Foundation'] : source;
 const label = `${name} ${kind} -> ${target} (canonical pointerBytes=${canonicalPointerBytes})`;
 const artifacts = process.env.TOWER_TEST_ARTIFACTS;
 const path = artifacts && `${artifacts}/${name}.${kind}`;
 if (path) {
  await mkdir(artifacts, {recursive:true});
  await writeFile(`${path}.tower`, input);
 }
 phase(`${label}: compile begin`);
 const result = llvm.compile(input, {target});
 if (path) await writeFile(`${path}.compile.json`, JSON.stringify({target, canonicalPointerBytes,
  status:result.status, error:result.error, errorOffset:result.errorOffset}));
 phase(`${label}: compile ${result.status}`);
 row[`LLVM ${kind} compilation`] = result.status;
 if (result.status !== 'compiled') {
  row['compiler error'] = label + ': ' + (result.error || result.status);
  return [{compiled:false}];
 }
 if (path) await writeFile(`${path}.wasm`, result.wasm);
 const executed = await executeWasm(result);
 if (path) await writeFile(`${path}.execution.json`, JSON.stringify(executed));
 phase(`${label}: execute ${executed.status} output=${JSON.stringify(executed.output)}`);
 row[`LLVM ${kind} status`] = executed.status;
 row[`LLVM ${kind} error`] = executed.error;
 row[`LLVM ${kind} truncated`] = String(executed.outputTruncated);
 row[`LLVM ${kind} output`] = executed.output;
 return [{compiled:true}];
}

async function runProgram(name, file, engine, suffix, selection) {
 const entry = '.tower/tests/' + file;
 const companion = '.tower/tests/' + name + suffix;
 const source = fixtureSource(entry);
 const backend = engine === 'LLVM' ? await llvmHost() : undefined;
 const runs = [];
 active = {name, file, source, llvm:backend, runs};
 try {
  tower.configureModules({entry});
  backend?.configureModules({entry});
  await verify(driver);
  checkObserved(companion, selection, engine, runs);
 } finally {
  active = undefined;
  backend?.configureModules(project);
  tower.configureModules(project);
 }
}

verify('tests/compiletime_browser/inventory', []);
