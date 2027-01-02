import {backendTextModules, decimalTextModules, testDataModules} from './backend_text_modules.mjs';
import assert from 'node:assert/strict';
import {test} from 'node:test';
import {Worker} from 'node:worker_threads';
import {readFileSync} from 'node:fs';
import {readFile} from 'node:fs/promises';
import {compilerThreads} from '../src/compiler-threads.mjs';
import {TowerWASI} from '../src/wasi-host.mjs';
import {loadTower} from '../src/tower-host.mjs';
import {copyText, guestString} from './guest_text.mjs';
import {generatedSource} from './generated_source.mjs';
import {selectedTestSteps} from './selected_test.mjs';
import {threadsWasm, towerWasm, workWasm} from './build_files.mjs';

const phase = (name, details = {}) => {
  if (process.env.TOWER_TEST_PHASES === '1') console.error(JSON.stringify({phase:name, ...details}));
};

let bytes;
try { bytes = await readFile(workWasm); }
catch (error) {
  if (error.code !== 'ENOENT' || process.env.TOWER_REQUIRE_THREADS === '1') throw error;
}

const scaffolding = new URL('../../scaffolding/', import.meta.url);
async function readModules(modules) {
  return Object.fromEntries(await Promise.all(modules.map(async path =>
    [path, await readFile(new URL(path + '.tower', scaffolding), 'utf8')])));
}

async function selected(name, imports, settle) {
  const entry = 'compiler_threads.tower', suffix = '_' + name + '_test.tower';
  const files = await Promise.all([entry, 'compiler_threads' + suffix].map(async path =>
    ({path, text:await readFile(new URL(path, import.meta.url), 'utf8')})));
  const modules = ['bedrock','foundation_syntax','types','foundation','tower',...testDataModules,...backendTextModules];
  const builtins = await readModules(modules);
  const image = await readFile(towerWasm);
  const checks = await loadTower(image, undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower:builtins.tower, builtins, imports, threads:{capacity:1}});
  try {
    for (const _ of selectedTestSteps(checks, entry, 65536, {files, suffix}, 2048)) {
      if (settle) await settle();
    }
  } finally { checks.close(); }
}

async function withPool(options, run) {
  const module = await WebAssembly.compile(bytes);
  const transport = await compilerThreads(module, options);
  try {
    const wasi = new TowerWASI();
    const instance = await WebAssembly.instantiate(module, {
      env:{...transport.env, ...options.env?.(transport.env)}, wasi:transport.wasi, wasi_snapshot_preview1:wasi.wasiImport,
    });
    transport.attach(instance);
    wasi.initialize(instance);
    await run(instance.exports, transport);
  } finally { transport.close(); }
}

test('a thread calls JavaScript for the shared heap only after the memory has grown', {skip:!bytes}, async t => {
  let checks = 0;
  const env = ({work_host_check:check}) => ({work_host_check() { checks++; check(); }});
  await withPool({capacity:1, env}, (wasm, transport) => {
    const peer = structuredClone(transport.memory);
    const refresh = t.mock.method(transport.memory, 'grow');
    const calls = () => {
      checks = 0;
      refresh.mock.resetCalls();
      assert.equal(wasm.heap_alone(1000), 0);
      return [checks, refresh.mock.callCount()];
    };
    calls();
    assert.deepEqual(calls(), [0, 0]);
    peer.grow(1);
    assert.deepEqual(calls(), [1, 1]);
    assert.deepEqual(calls(), [0, 0]);
  });
});

test('threads take turns in the shared heap, and all of them end after one has failed', {skip:!bytes}, async () => {
  let pending, code, running, texts;
  async function run(name, failingClock) {
    let status, failures;
    const workerFactory = url => {
      const child = new Worker(failingClock ? new URL('./compiler-clock-worker.mjs', import.meta.url) : url);
      const post = child.postMessage.bind(child);
      child.postMessage = message => { if (message.initialize) ({status, failures} = message); post(message); };
      return child;
    };
    await withPool({workerFactory}, async wasm => {
      try { code = wasm[name](12); } catch { code = -1; }
      for (let waits = 0; status.includes(2) && waits < 500; waits++) await new Promise(done => setTimeout(done, 10));
      running = status.filter(state => state === 2).length;
      const size = failures.length / status.length;
      texts = Array.from(status, (_, slot) => Buffer.from(failures.slice(slot * size, (slot + 1) * size)).toString().split('\0')[0]);
    });
  }
  await selected('heap', {
    request_heap(ctx, name, failingClock) { pending = run(guestString(ctx, name), failingClock); },
    waiting:() => Boolean(pending),
    heap_code:() => code,
    heap_running:() => running,
    heap_failure:(ctx, slot) => copyText(ctx, texts[slot]),
  }, async () => { try { await pending; } finally { pending = undefined; } });
});

test('the Tower pool overlaps four distinct Wasm threads and reuses their jobs', {skip:!bytes}, async () => {
  phase('pool:start');
  let repeat = 0;
  await withPool({}, wasm => selected('pool', {run_pool() {
    const result = wasm.main();
    phase('pool:completed', {repeat:repeat++, result});
    return result;
  }}));
});

test('a joined pthread returns its physical slot before the next four-lane pool', {skip:!bytes}, async t => {
  const gate = new Int32Array(new SharedArrayBuffer(Int32Array.BYTES_PER_ELEMENT));
  let status;
  const exits = [];
  function workerFactory(url) {
    const child = exits.length ? new Worker(url) :
      new Worker(new URL('./compiler-handoff-worker.mjs', import.meta.url), {workerData:gate});
    exits.push(new Promise(resolve => child.once('exit', resolve)));
    if (exits.length === 1) {
      const post = child.postMessage.bind(child);
      child.postMessage = (message, ...args) => {
        if (message.initialize) status = message.status;
        return post(message, ...args);
      };
    }
    return child;
  }
  try {
    await withPool({workerFactory}, wasm => {
      const wait = Atomics.wait;
      t.mock.method(Atomics, 'wait', (array, slot, ...args) => {
        if (array === status && slot === 0) {
          Atomics.store(gate, 0, 1);
          Atomics.notify(gate, 0);
        }
        return wait(array, slot, ...args);
      });
      return selected('handoff', {run_pool:() => wasm.main(), handoff_gate:() => Atomics.load(gate, 0)});
    });
  } finally { await Promise.all(exits); }
});

test('a worker trap interrupts a blocked coordinator through shared failure state', {skip:!bytes}, async () => {
  phase('trap:start');
  await withPool({workerURL:new URL('./compiler-failure-worker.mjs', import.meta.url)}, (wasm, transport) =>
    selected('trap', {
      run_until_trap(ctx) {
        try { wasm.main(); }
        catch (error) { return copyText(ctx, error.message); }
        return copyText(ctx, '');
      },
      transport_failed:() => transport.failed(),
    }));
  phase('trap:completed');
});

test('declaration, body checking, lowering and staging are deterministic at 1/2/4/8 workers', {skip:!bytes}, async () => {
  const lrPath = process.env.TOWER_TEST_LR_WASM;
  const compiler = await WebAssembly.compile(await readFile(threadsWasm));
  const lrFixture = lrPath && await WebAssembly.compile(await readFile(lrPath));
  const grammar = await readModules(['bedrock','foundation_syntax','types','foundation','tower']);
  // Inputs imported by the fixture programs and their four Tower source producers.
  const libraries = await readModules(['library/vector','tests/generic_body_cases','tests/stress_sources',
    'tests/decltype_expressions','tests/declaration_continuations','tests/declaration_inference',
    'tests/declaration_operands','tests/enum_expressions','tests/default_initialization',
    'tests/named_initialization','tests/struct_values','tests/known_bindings',
    'tests/utility_checks','library/bytes','library/bytes_interface','library/bytes_types','library/platform',
    ...decimalTextModules,'library/hex_text','compiler/host_text']);
  const files = Object.entries(libraries).map(([name, text]) => ({path:'.tower/' + name + '.tower', text}));
  const sources = new Map();
  const fixturePath = path => {
    if (!/^[a-z0-9_]+(?:\/[a-z0-9_]+)*$/.test(path)) throw new Error('Invalid compiler thread fixture ' + path);
    return new URL('tests/' + path + '.tower', scaffolding);
  };
  const fixture = path => {
    if (!sources.has(path)) sources.set(path, readFileSync(fixturePath(path), 'utf8'));
    return sources.get(path);
  };
  let tower, capacity, pending, lrCode, result, foundationSize;
  const live = new Set(), mounted = [];
  const open = image => loadTower(image, undefined, grammar.foundation, undefined, grammar.bedrock,
    {tower:grammar.tower, builtins:grammar, project:{files}, threads:{capacity}});
  function start(operation) {
    if (pending) throw new Error('Overlapping compiler test requests');
    pending = operation();
  }
  async function settle() {
    try { await pending; } finally { pending = undefined; }
  }
  function destroy(handle) {
    tower.destroyExecution(handle);
    live.delete(handle);
  }
  const imports = {
    request_open(_, workers) {
      capacity = workers;
      phase('compiler:load', {capacity});
      start(async () => { tower = await open(compiler); });
    },
    request_source(ctx, key) {
      const path = guestString(ctx, key);
      start(async () => {
        const source = await generatedSource(tower, fixturePath(path));
        sources.set(path, source);
      });
    },
    request_lr() {
      start(async () => {
        const lr = lrFixture ? await open(lrFixture) : tower;
        try { lrCode = lr.exports.lr_work_tests(); }
        finally { if (lrFixture) lr.close(); }
      });
    },
    waiting:() => Boolean(pending),
    lr_code:() => lrCode,
    semantic_world:(_, width) => tower.exports.semantic_world_tests(width),
    mount_fixture(ctx, filename, key) {
      mounted.push({path:guestString(ctx, filename), text:fixture(guestString(ctx, key))});
    },
    configure_entry(ctx, entry) {
      tower.configureModules({entry:guestString(ctx, entry), files:mounted.splice(0)});
    },
    compile_fixture(ctx, key, width) {
      const path = guestString(ctx, key);
      phase('fixture:compile', {capacity, path, width});
      const handle = tower.compile(fixture(path), {pointerBytes:width});
      live.add(handle);
      result = undefined;
      return handle;
    },
    select_fast:(_, handle) => tower.useFast(handle),
    repeat_fast(_, handle) {
      result = undefined;
      return tower.exports.tw_test_repeat_fast(handle);
    },
    execute_step(_, handle, budget) {
      const step = tower.execute(handle, budget);
      step.output = (result?.output ?? '') + step.output;
      result = step;
    },
    executing:() => result.status === 'executing',
    status_text:ctx => copyText(ctx, result.status),
    output_text:ctx => copyText(ctx, result.output),
    diagnostic:ctx => copyText(ctx, result.error ?? ''),
    diagnostic_offset:() => result.errorOffset,
    foundation_text(ctx, handle) {
      const text = tower.foundation(handle).source;
      foundationSize = Buffer.byteLength(text);
      return copyText(ctx, text);
    },
    foundation_size:() => foundationSize,
    output_size:() => Buffer.byteLength(result.output),
    destroy_fixture:(_, handle) => destroy(handle),
    close_compiler:() => tower.close(),
    closed_compile_error(ctx, source) {
      const input = guestString(ctx, source);
      let handle;
      try { handle = tower.compile(input); }
      catch (error) { return copyText(ctx, error.message); }
      destroy(handle);
      return copyText(ctx, '');
    },
  };
  try { await selected('determinism', imports, settle); }
  finally {
    try { await settle(); }
    finally {
      try { for (const handle of live) destroy(handle); }
      finally { tower?.close(); }
    }
  }
});
