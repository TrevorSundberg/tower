import {backendTextModules, fixtureModules} from './backend_text_modules.mjs';
import {test} from 'node:test';
import {readFile,writeFile,mkdir} from 'node:fs/promises';
import {loadTower} from '../src/tower-host.mjs';
import {loadLLVM, executeWasm} from '../src/llvm-host.mjs';
import {stdinReader} from '../src/platform.mjs';
import {guestString} from './guest_text.mjs';
import {runSelectedTest} from './selected_test.mjs';

const root = new URL('../../', import.meta.url);
const read = path => readFile(new URL(path, root));
const source = path => readFile(new URL(path + '.tower', root), 'utf8');
const wasm = await WebAssembly.compile(await readFile(process.env.TOWER_TEST_WASM ||
  new URL('build/browser-wasi/tower.wasm', root)));
const builtins = Object.fromEntries(await Promise.all(
  ['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower'].map(async name =>
    [name, await source('scaffolding/' + name)])));
const language = {builtins, tower:builtins.tower};
const subjectFiles = [{path:'.tower/library/platform.tower', text:await source('scaffolding/library/platform')}];
function openTower(options) {
  return loadTower(wasm, undefined, builtins.foundation, undefined, builtins.bedrock,
    {...language, project:{files:subjectFiles}, ...options});
}
const tower = await openTower();
test.after(() => tower.close());
const llvm = await loadLLVM(await readFile(process.env.TOWER_TEST_LLVM_WASM ||
  new URL('build/browser-wasi-llvm/tower-llvm.wasm', root)), undefined, builtins.foundation, undefined,
  builtins.bedrock, language);
llvm.configureModules({files:subjectFiles});
if(process.env.TOWER_TEST_PHASES){
 const phase=(label,context)=>console.log(JSON.stringify({case:context.name,phase:label,pid:process.pid,
  milliseconds:performance.now(),cpu:process.cpuUsage(),maxRssKiB:process.resourceUsage().maxRSS,
  portableCapacityBytes:tower.exports.memory.buffer.byteLength,llvmCapacityBytes:llvm.memoryCapacityBytes()}));
 test.beforeEach(context=>phase('start',context));test.afterEach(context=>phase('released',context));
}
// Interpreter observations are synchronous. Collect the asynchronous Wasm
// instantiations before entering the selected Tower assertion.
async function observeLLVM(source) {
  const compiled = llvm.compile(source);
  const fields = {compilation:compiled.status, diagnostic:compiled.error ?? ''};
  if (compiled.status !== 'compiled') return fields;
  fields.imports = WebAssembly.Module.imports(await WebAssembly.compile(compiled.wasm));
  try { return {...fields, ...await executeWasm(compiled)}; }
  catch (error) { return {...fields, status:'rejected', error:error.message, linkError:error instanceof WebAssembly.LinkError}; }
}

async function checkPlatform(entry, fixtures, expected) {
  const programs = new Map();
  for (const name of fixtures) {
    const text = await source('scaffolding/tests/' + name);
    programs.set(name, {source:text, llvm:await observeLLVM(text)});
  }

  return runPlatformChecks(entry, programs, {expected});
}

async function runPlatformChecks(entry, programs, {expected, independent, canonical, chunks = 10} = {}) {
  let result;
  function program(context, name) {
    const key = guestString(context, name);
    if (!programs.has(key)) throw new Error('Missing platform fixture ' + key);
    return programs.get(key);
  }
  let handle;
  let owner;
  function openExecution(host, text, width, fast) {
    if (handle !== undefined) throw new Error('Platform execution is still open');
    owner = host;
    handle = owner.compile(text, {pointerBytes:width});
    if (fast) owner.useFast(handle);
  }
  function closeExecution() {
    if (handle !== undefined) owner.destroyExecution(handle);
    handle = undefined;
  }
  const imports = {
    platform_open(context, name, width, fast) {
      const fixture = program(context, name);
      openExecution(tower, fixture.source, width, fast);
      if (fixture.openStdin) owner.setStdin(handle, fixture.openStdin());
      else if (fixture.stdin !== undefined) owner.setStdin(handle, fixture.stdin);
    },
    platform_reopen(context, text, width, fast) {
      openExecution(independent, guestString(context, text), width, fast);
    },
    platform_open_source(context, text) {
      openExecution(tower, guestString(context, text), 4, false);
    },
    platform_keep_foundation(context, width, text) {
      canonical.set(width, guestString(context, text));
    },
    platform_step(_context, budget) {
      result = owner.execute(handle, budget);
      return result.status === 'executing';
    },
    platform_steps() {
      if (!Number.isInteger(result.steps) || result.steps < 0 || result.steps > 0xffffffff)
        throw new Error('Invalid platform step count');
      return result.steps;
    },
    platform_close: closeExecution,
    platform_llvm(context, name) { result = program(context, name).llvm; },
    platform_link_error: () => result.linkError === true,
    platform_has_import(context, mod, name) {
      const moduleName = guestString(context, mod), importName = guestString(context, name);
      return result.imports.some(item => item.module === moduleName && item.name === importName);
    },
    platform_observation(context, field, length) {
      const key = guestString(context, field);
      let value;
      if (key === 'expected') value = expected;
      else if (key === 'foundation') value = owner.foundation(handle).source;
      else value = result[key];
      const bytes = typeof value === 'string' ? Buffer.from(value) : value;
      if (!Buffer.isBuffer(bytes)) throw new Error('Missing platform field ' + key);
      const pointer = context.allocate(bytes.length + 1);
      if (!pointer) throw new Error('Cannot allocate platform field ' + key);
      const memory = context.memory();
      memory.set(bytes, pointer);
      memory[pointer + bytes.length] = 0;
      new DataView(memory.buffer, memory.byteOffset).setUint32(Number(length), bytes.length, true);
      return pointer;
    },
  };
  const modules = [...fixtureModules, ...backendTextModules];
  const files = await Promise.all(modules.map(async name => ({
    path:'.tower/' + name + '.tower', text:await source('scaffolding/' + name),
  })));
  for (const name of ['platform_observations', entry]) {
    files.push({path:name + '.tower', text:await source('playground/src/' + name)});
  }
  const checks = await openTower({project:{files}, threads:{capacity:1}, imports});
  try { runSelectedTest(checks, entry + '.tower', chunks, {files, suffix:'_browser_test.tower'}); }
  finally { closeExecution(); checks.close(); }
}

test('platform abort preserves its exact foreign signature and terminates on invocation', () =>
  checkPlatform('platform_abort_test', ['platform_abort_unused', 'platform_abort', 'platform_abort_parameter',
    'platform_abort_result', 'platform_unknown_external', 'platform_abort_staged']));

test('platform writes share byte ordering and UTF-8 decoding across interpreter and Wasm', async () =>
  checkPlatform('platform_writes_test', ['platform_writes'], await read('scaffolding/tests/platform_writes.expected')));

test('platform reads UTF-8 stdin independently for each execution', async () => {
  const text = await source('scaffolding/tests/platform_reads');
  const compiled = llvm.compile(text);
  if (compiled.status !== 'compiled') throw new Error(compiled.error);
  const programs = new Map();
  for (const [name, stdin] of [['bytes', 'λ\0'], ['unread', 'abcdefgh'], ['omitted', undefined]]) {
    programs.set(name, {source:text, stdin, llvm:await executeWasm(compiled, undefined, {stdin})});
  }
  const openStdin = () => stdinReader('λ\0');
  programs.set('reader', {source:text, openStdin, llvm:await executeWasm(compiled, undefined, {stdin:openStdin()})});
  programs.set('worker', {source:await source('scaffolding/tests/platform_worker_io'), stdin:'λxy'});
  await runPlatformChecks('platform_reads_test', programs);
});
test('pure Wasm exports bind directly as external imports, and tables can supply the function', async () => {
  const programs = new Map();
  async function compileFixture(name, fixture) {
    const result = llvm.compile(await source('scaffolding/tests/' + fixture));
    const diagnostic = result.status === 'error'
      ? `${fixture}.tower (${result.errorFile ?? 'input'} at byte ${result.errorOffset}): ${result.error}`
      : result.error;
    programs.set(name, {llvm:{compilation:result.status, diagnostic}});
    return result;
  }

  const provider = await compileFixture('provider', 'platform_twice_provider');
  if (provider.status === 'compiled') {
    const {instance} = await WebAssembly.instantiate(provider.wasm, {});
    const consumer = await compileFixture('consumer', 'platform_twice_consumer');
    if (consumer.status === 'compiled') {
      const runWith = twice => executeWasm(consumer, () => {}, {imports:{twice:{wasm:twice}}});
      programs.set('direct', {llvm:await runWith(instance.exports.twice)});
      const table = new WebAssembly.Table({element:'anyfunc', initial:1});
      table.set(0, instance.exports.twice);
      programs.set('table', {llvm:await runWith(table.get(0))});
    }
  }
  await runPlatformChecks('platform_wasm_imports_test', programs);
});
test('built-ins and ordinary functions share calls and typed argument validation', async () => {
  const text = await source('scaffolding/tests/platform_calls');
  const programs = new Map([['platform_calls', {source:text}]]);
  const canonical = new Map();
  const independent = await openTower();
  try {
    await runPlatformChecks('platform_calls_test', programs, {independent, canonical, chunks:32});
  } finally { independent.close(); }

  programs.get('platform_calls').llvm = await observeLLVM(text);
  programs.set('foundation32', {llvm:await observeLLVM(canonical.get(4))});
  await runPlatformChecks('platform_calls_wasm_test', programs);
  if (process.env.TOWER_TEST_ARTIFACTS) {
    await mkdir(process.env.TOWER_TEST_ARTIFACTS, {recursive:true});
    for (const [width, foundation] of canonical)
      await writeFile(`${process.env.TOWER_TEST_ARTIFACTS}/platform_calls_${width * 8}.tower`, foundation);
  }
});
