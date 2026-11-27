import {after, test} from 'node:test';
import {moduleText, selectedCases} from './module_case_host.mjs';
import {numberField} from './parser_observations.mjs';
import {readFile} from 'node:fs/promises';
import {readFileSync} from 'node:fs';
import {loadTower as createTower} from '../src/tower-host.mjs';
import {builtins, files, generatedSource, loadTowerBytes} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openTower, runSelectedTest} from './compiler_test_host.mjs';
import {compare_results} from './comparison_host.mjs';
import {copyText} from './guest_text.mjs';
const wasm = await WebAssembly.compile(await readFile(process.env.TOWER_TEST_WASM ||
  new URL('../../build/browser-wasi/tower.wasm', import.meta.url)));
const tower = await loadTowerBytes(wasm, undefined, builtins.foundation);
after(() => tower.close());

// Return the terminal response with every output slice, or the last response
// at the caller's limit. The Tower callers check the turn count.
function executeSlices(handle, budget, limit) {
  let result, output = '', turns = 0;
  do {
    result = tower.execute(handle, budget);
    output += result.output;
    ++turns;
  } while (turns < limit && result.status === 'executing');
  return {result:{...result, output}, turns};
}

async function openExampleChecks() {
  let handle, step, fast;
  function closeExample() {
    if (handle !== undefined) tower.destroyExecution(handle);
    handle = step = undefined;
  }
  const imports = {
    compare_results,
    example_open(context, path, width) {
      handle = tower.compile(fixtureSource(guestString(context, path)), {pointerBytes:width});
      fast = false;
    },
    example_close:closeExample,
    example_fast() { tower.useFast(handle); fast = true; },
    example_step(_context, budget) {
      step = tower.execute(handle, budget);
      return step.steps;
    },
    example_slices(_context, budget, limit) {
      const {result, turns} = executeSlices(handle, budget, limit);
      step = result;
      return turns;
    },
    example_status_is: (context, status) => step.status === guestString(context, status),
    example_result(context) {
      const cache = fast ? tower.fastStats(handle) : null;
      return copyText(context, JSON.stringify({...step, cache}));
    },
  };
  const assertionFiles = files.filter(({path}) => path.endsWith('_fast_graph_test.tower') ||
    ['.tower/tests/fast_graph_examples.tower', '.tower/tests/browser_comparison.tower',
      '.tower/library/testing.tower', '.tower/backend/text.tower', '.tower/library/vector.tower'].includes(path));
  const host = await createTower(wasm, undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower:builtins.tower, builtins, imports, project:{files:assertionFiles}, threads:{capacity:1}});
  return {host, closeExample};
}

let exampleChecks;
after(async () => (await exampleChecks)?.host.close());
function registerExample(name) {
  test('fast and graph: ' + name, async () => {
    const {host, closeExample} = await (exampleChecks ??= openExampleChecks());
    try {
      runSelectedTest(host, '.tower/examples/' + name + '_fast_graph_test.tower',
        undefined, {suffix:'_browser_test.tower'});
    } finally { closeExample(); } // A guest assertion can bypass defer.
  });
}
registerExample('execution');
registerExample('functions');
registerExample('increment');
registerExample('inference');
registerExample('templates');
registerExample('structs');
registerExample('memory');

const generated = new Map();
let machine, response, cache;
const fastCase = selectedCases('fast_cases', {
  compare_results,
  fast_open(ctx, source, pointerBytes) {
    machine = tower.compile(guestString(ctx, source), {pointerBytes});
    cache = undefined;
  },
  fast_close() { tower.destroyExecution(machine); machine = undefined; },
  fast_step(_, budget, limit) {
    const {result, turns} = executeSlices(machine, budget, limit);
    response = result;
    return turns;
  },
  fast_select(ctx) {
    try { tower.useFast(machine); return 0; }
    catch (error) { return moduleText(ctx, error.message); }
  },
  fast_record(ctx, selected) {
    cache = selected ? tower.fastStats(machine) : null;
    return moduleText(ctx, JSON.stringify({...response, cache}));
  },
  fast_field:(ctx, field) => moduleText(ctx, response[guestString(ctx, field)]),
  fast_steps:() => numberField(response.steps),
  fast_stat:(ctx, field) => numberField(cache[guestString(ctx, field)]),
  fast_input(ctx, path) { return moduleText(ctx, fixtureSource(guestString(ctx, path))); },
  fast_generated(ctx, name) { return moduleText(ctx, generated.get(guestString(ctx, name))); },
});
async function checkFast(name) {
  try { await fastCase(name, 1000); }
  finally {
    if (machine !== undefined) tower.destroyExecution(machine);
    machine = response = cache = undefined;
    generated.clear();
  }
}

test('all integer operations, widths, signed comparisons, conversions and traps', () => checkFast('integer'));
test('effects, aliasing, negative indices, copies, strings and empty modules', () => checkFast('effects'));
test('wide operands do not impose byte-sized program limits', async () => {
  for (const name of ['wide_declarations', 'wide_functions', 'wide_registers']) {
    const path = new URL('../../scaffolding/tests/stress/' + name + '.tower', import.meta.url);
    generated.set(name, await generatedSource(tower, path));
  }
  await checkFast('wide');
});
test('cancellation slices, cache lifetime, invalid programs and output limits', async () => {
  const owner = '.tower/tests/fast_cancellation.tower';
  const source = fixtureSource(owner);
  const subject = await openTower();
  let handle, result;
  const checks = await openTower({threads:{capacity:1}, imports:{
    cancel_nodes: () => subject.exports.tw_live_nodes(),
    cancel_components: () => subject.exports.tower_component_get_allocated_count(),
    cancel_allocations: () => subject.exports.tw_live_allocations(),
    cancel_open() { handle = subject.compile(source); },
    cancel_destroy() { subject.destroyExecution(handle); handle = undefined; },
    cancel_fast() {
      try { subject.useFast(handle); return true; }
      catch (error) {
        if (/before executing/.test(error.message)) return false;
        throw error;
      }
    },
    cancel_step(_context, budget) {
      result = subject.execute(handle, budget);
      return result.steps;
    },
    cancel_executing: () => result.status === 'executing',
    cancel_truncated: () => result.outputTruncated,
  }});
  try { runSelectedTest(checks, owner); }
  finally { if (handle !== undefined) subject.destroyExecution(handle); }
  await checkFast('invalid');
});

async function openCfgChecks() {
  const assertionFiles = files.filter(({path}) => path.startsWith('.tower/compiler/semantic_statements_cfg_') ||
    ['.tower/backend/text.tower', '.tower/library/testing.tower', '.tower/library/test_fixtures.tower',
      '.tower/library/vector.tower'].includes(path));
  const inputs = new URL('../../scaffolding/tests/semantic_statements_cfg_inputs/', import.meta.url);
  const handles = new Set();
  const encoder = new TextEncoder();
  let step;

  // Returned buffers live in the assertion guest. Never retain a memory view
  // across an allocation. All subject executions use the original input entry.
  function copy(context, data, size) {
    const bytes = typeof data === 'string' ? encoder.encode(data) : data;
    const pointer = context.allocate(bytes.length + 1);
    if (!pointer) throw new Error('Cannot allocate CFG observation');
    const memory = context.memory();
    memory.set(bytes, pointer);
    memory[pointer + bytes.length] = 0;
    if (size) {
      const view = new DataView(memory.buffer, memory.byteOffset, memory.byteLength);
      if (context.pointerBytes === 8) view.setBigUint64(Number(size), BigInt(bytes.length), true);
      else view.setUint32(Number(size), bytes.length, true);
    }
    return pointer;
  }

  const imports = {
    cfg_file(context, path, size) {
      const file = guestString(context, path);
      if (!/^[a-z_]+\.(tower|expected)$/.test(file)) throw new Error('Invalid CFG fixture name');
      return copy(context, readFileSync(new URL(file, inputs)), size);
    },
    cfg_open(context, source, width) {
      const handle = tower.compile(guestString(context, source), {pointerBytes:width});
      handles.add(handle);
      return handle;
    },
    cfg_close(_context, handle) {
      tower.destroyExecution(handle);
      handles.delete(handle);
    },
    cfg_fast(context, handle) {
      let message = '';
      try { tower.useFast(handle); }
      catch (error) { message = error.message; }
      return copy(context, message);
    },
    cfg_foundation(context, handle, size) {
      const result = tower.foundation(handle);
      if (result.error) throw new Error(result.error);
      return copy(context, result.source, size);
    },
    cfg_step(_context, handle, budget) {
      step = tower.execute(handle, budget);
      return step.output.length !== 0;
    },
    cfg_steps: () => step.steps,
    cfg_executing: () => step.status === 'executing',
    cfg_truncated: () => step.outputTruncated,
    cfg_offset: () => step.errorOffset,
    cfg_field: (context, name, size) => copy(context, step[guestString(context, name)], size),
  };
  const host = await createTower(wasm, undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower:builtins.tower, builtins, imports, project:{files:assertionFiles}, threads:{capacity:1}});
  function run(name) {
    try {
      runSelectedTest(host, '.tower/compiler/semantic_statements_cfg_' + name + '_test.tower',
        undefined, {suffix:'_browser_test.tower'});
    } finally {
      for (const handle of handles) tower.destroyExecution(handle);
      handles.clear();
      step = undefined;
    }
  }
  return {run, close:host.close};
}

// Both names share one assertion worker only when a CFG registration runs.
let cfgChecks;
after(async () => (await cfgChecks)?.close());
async function checkCfg(name) {
  const checks = await (cfgChecks ??= openCfgChecks());
  checks.run(name);
}

test('foundation CFG labels, forward edges and parallel-copy loops round trip', () => checkCfg('roundtrip'));
test('CFG validation and explicit traps use the shared semantic path', () => checkCfg('validation'));
