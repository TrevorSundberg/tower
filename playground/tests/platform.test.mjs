import {test} from 'node:test';
import {readFile,writeFile,mkdir} from 'node:fs/promises';
import {readFileSync} from 'node:fs';
import {loadTower} from '../src/tower-host.mjs';
import {loadLLVM, executeWasm} from '../src/llvm-host.mjs';
import {guestString} from './guest_text.mjs';
import {selectedTestSteps} from './selected_test.mjs';

const root = new URL('../../', import.meta.url);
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
function fixture(name, encoding) {
  if (!/^[a-z0-9_]+\.(tower|expected)$/.test(name)) throw new Error('Invalid platform fixture ' + name);
  return readFileSync(new URL('scaffolding/tests/' + name, root), encoding);
}

async function runPlatformChecks(entry, {independent, canonical, chunks = 10} = {}) {
  let built, exported, result, pending;
  function compile(text, name) {
    built = llvm.compile(text);
    const diagnostic = built.status === 'error'
      ? `${name} (${built.errorFile ?? 'input'} at byte ${built.errorOffset}): ${built.error}`
      : built.error ?? '';
    result = {compilation:built.status, diagnostic};
  }
  async function run(imports) {
    result.imports = WebAssembly.Module.imports(await WebAssembly.compile(built.wasm));
    try { Object.assign(result, await executeWasm(built, undefined, {imports})); }
    catch (error) {
      Object.assign(result, {status:'rejected', error:error.message, linkError:error instanceof WebAssembly.LinkError});
    }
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
      openExecution(tower, fixture(guestString(context, name) + '.tower', 'utf8'), width, fast);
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
    },
    platform_steps() {
      if (!Number.isInteger(result.steps) || result.steps < 0 || result.steps > 0xffffffff)
        throw new Error('Invalid platform step count');
      return result.steps;
    },
    platform_close: closeExecution,
    platform_compile(context, name) {
      const file = guestString(context, name) + '.tower';
      compile(fixture(file, 'utf8'), file);
    },
    platform_compile_foundation(_context, width) {
      if (!canonical.has(width)) throw new Error('Missing saved Foundation for pointer width ' + width);
      compile(canonical.get(width), 'Foundation');
    },
    platform_export(context, name) {
      const instance = new WebAssembly.Instance(new WebAssembly.Module(built.wasm), {});
      exported = instance.exports[guestString(context, name)];
    },
    platform_through_table() {
      const table = new WebAssembly.Table({element:'anyfunc', initial:1});
      table.set(0, exported);
      exported = table.get(0);
    },
    platform_execute(context, name) {
      pending = run(name ? {[guestString(context, name)]:{wasm:exported}} : {});
    },
    platform_pending: () => Boolean(pending),
    platform_read_expected(context, file) { result = {expected:fixture(guestString(context, file))}; },
    platform_link_error: () => result.linkError === true,
    platform_import_count: () => result.imports.length,
    platform_observation(context, field, length, importIndex) {
      const key = guestString(context, field);
      let value;
      if (importIndex >= 0) value = result.imports[importIndex][key];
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
  const modules = ['library/testing', 'library/test_fixtures', 'library/vector', 'backend/text'];
  const files = await Promise.all(modules.map(async name => ({
    path:'.tower/' + name + '.tower', text:await source('scaffolding/' + name),
  })));
  for (const name of ['platform_observations', entry]) {
    files.push({path:name + '.tower', text:await source('playground/src/' + name)});
  }
  const checks = await openTower({project:{files}, threads:{capacity:1}, imports});
  try {
    for (const _ of selectedTestSteps(checks, entry + '.tower', chunks, {suffix:'_browser_test.tower'})) {
      try { await pending; } finally { pending = undefined; }
    }
  } finally {
    try { await pending; } finally { closeExecution(); checks.close(); }
  }
}

test('platform abort preserves its exact foreign signature and terminates on invocation', () =>
  runPlatformChecks('platform_abort_test'));
test('platform writes share byte ordering and UTF-8 decoding across interpreter and Wasm', () =>
  runPlatformChecks('platform_writes_test'));
test('pure Wasm exports bind directly as external imports, and tables can supply the function', () =>
  runPlatformChecks('platform_wasm_imports_test'));
test('built-ins and ordinary functions share calls and typed argument validation', async () => {
  const canonical = new Map();
  const independent = await openTower();
  try {
    await runPlatformChecks('platform_calls_test', {independent, canonical, chunks:32});
  } finally { independent.close(); }

  await runPlatformChecks('platform_calls_wasm_test', {canonical});
  if (process.env.TOWER_TEST_ARTIFACTS) {
    await mkdir(process.env.TOWER_TEST_ARTIFACTS, {recursive:true});
    for (const [width, foundation] of canonical)
      await writeFile(`${process.env.TOWER_TEST_ARTIFACTS}/platform_calls_${width * 8}.tower`, foundation);
  }
});
