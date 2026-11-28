// Transport the observed Chromium receipt to an ordinary selected Tower test.
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {loadTower} from '../src/tower-host.mjs';
import {guestString, copyText} from '../tests/guest_text.mjs';
import {runSelectedTest, selectedTestSteps} from '../tests/selected_test.mjs';

export async function openBrowserChecks(compilerBytes) {
  const image = process.env.TOWER_TEST_WASM ? await readFile(process.env.TOWER_TEST_WASM) :
    compilerBytes ?? await readFile(new URL('../../build/browser-wasi/tower.wasm', import.meta.url));
  const modules = ['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower',
    'library/testing', 'library/test_data', 'backend/text', 'library/vector'];
  const builtins = Object.fromEntries(await Promise.all(modules.map(async name =>
    [name, await readFile(new URL('../../scaffolding/'+name+'.tower', import.meta.url), 'utf8')])));
  const entry = 'browser_workers.tower';
  const companions = ['plan', 'isolation', 'lifecycle', 'results',
    'retirement_plan', 'trace_clock', 'trace_loss', 'phases'];
  const files = await Promise.all([entry, ...companions.map(name => 'browser_workers_'+name+'_test.tower')].map(async path =>
    ({path, text:await readFile(new URL(path, import.meta.url), 'utf8')})));
  let observation, phases;
  const field = (ctx, key) => observation[guestString(ctx, key)];
  const flag = value => {
    if (typeof value !== 'boolean') throw new Error('Missing or invalid boolean observation');
    return value;
  };
  const imports = {
    request_export(ctx, label, name, arity, first, second) {
      phases.command = {label:guestString(ctx, label), name:guestString(ctx, name), args:[first, second].slice(0, arity)};
    },
    request_fixture(_, index, fast) { phases.command = {index, fast:Boolean(fast)}; },
    phase_pending:() => Boolean(phases.command),
    export_result:() => typeof observation.code === 'number' ? observation.code : NaN,
    phase_error(ctx, prefix, suffix, appendResult) {
      phases.failure = guestString(ctx, prefix)+guestString(ctx, suffix)+(appendResult ? observation.code : '');
      return copyText(ctx, phases.failure);
    },
    retirement_trial(_, capacity, pageOwned, direct) {
      observation.trial = {capacity, pageOwned:Boolean(pageOwned), direct:Boolean(direct)};
    },
    plan_fixture(ctx, directory, name) {
      observation.fixtures.push({directory:guestString(ctx, directory), name:guestString(ctx, name)});
    },
    plan_trial(ctx, mode, capacity, ownership) {
      const trials = ownership ? observation.ownership : observation.trials;
      trials.push({mode:guestString(ctx, mode), capacity});
    },
    observed_count(ctx, key) {
      const count = field(ctx, key);
      if (!Number.isSafeInteger(count) || count < 0) throw new Error('Invalid count for '+guestString(ctx, key));
      return count;
    },
    observed_timestamp(ctx, key) {
      const value = field(ctx, key);
      return typeof value === 'number' ? value : NaN;
    },
    is_boolean_observation:(ctx, key) => typeof field(ctx, key) === 'boolean',
    observed_flag:(ctx, key) => flag(field(ctx, key)),
    observed_text:(ctx, key) => copyText(ctx, field(ctx, key)),
    has_observation:(ctx, key) => Object.hasOwn(observation, guestString(ctx, key)),
    boundary_label:(ctx, index) => copyText(ctx, observation.labels[index].label),
    fixture_count:() => observation.fixtures.length,
    fixture_name:(ctx, index) => copyText(ctx, observation.fixtures[index].name),
    result_count:(_, parallel) => observation.results[parallel].length,
    result_fast:(_, parallel, index) => flag(observation.results[parallel][index].fast),
    result_bytes(ctx, parallel, index, key, size) {
      const value = observation.results[parallel][index][guestString(ctx, key)];
      const ptr = copyText(ctx, value);
      const memory = ctx.memory();
      new DataView(memory.buffer, memory.byteOffset).setUint32(size, Buffer.byteLength(value), true);
      return ptr;
    },
  };
  const vm = await loadTower(image, undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower:builtins.tower, builtins, imports, threads:{capacity:1}});
  function run(name, receipt) {
    if (phases) throw new Error('Browser phase selection still active');
    observation = receipt;
    try { runSelectedTest(vm, entry, 2048, {files, suffix:'_'+name+'_test.tower'}); }
    finally { observation = undefined; }
  }
  function cancelPhases() {
    try { phases?.steps.return(); }
    finally { phases = observation = undefined; }
  }
  // Each browser request resumes the same selected test on the Node checker.
  // A cancelled worker may leave it suspended at its last dispatched phase.
  async function nextPhase(request) {
    const chunks = [];
    for await (const chunk of request) chunks.push(chunk);
    const {id, start, result} = JSON.parse(Buffer.concat(chunks).toString());
    if (start) {
      if (phases) throw new Error('Overlapping browser phase selections');
      observation = start;
      phases = {id, start, steps:selectedTestSteps(vm, entry, 65536, {files, suffix:'_phases_test.tower'}, 1024)};
    } else {
      if (!phases?.command || id !== phases.id) throw new Error('Stale browser phase response');
      observation = {...phases.start, ...result};
      phases.command = undefined;
    }
    try {
      while (!phases.command) {
        if (phases.steps.next().done) { cancelPhases(); return null; }
      }
      return phases.command;
    } catch (error) {
      const diagnostic = phases?.failure;
      cancelPhases();
      if (diagnostic) throw new Error(diagnostic, {cause:error});
      throw error;
    }
  }
  return {
    nextPhase, cancelPhases,
    sha256:createHash('sha256').update(image).digest('hex'),
    run,
    plan(selection) {
      const plan = {fixtures:[], ownership:[], trials:[]};
      if (selection !== undefined) plan.selection = selection;
      run('plan', plan);
      return plan;
    },
    clockCorrelation(traceEvents, syncId, timeline, clockDomain) {
      const events = Array.isArray(traceEvents) ? traceEvents : [];
      const markers = events.filter(event => event.name === 'clock_sync' && event.args?.sync_id === syncId);
      const timestamp = markers[0]?.ts;
      const before = timeline.find(event => event.event === 'trace.clock-sync.begin')?.at;
      const after = timeline.find(event => event.event === 'trace.clock-sync.end')?.at;
      run('trace_clock', {eventCount:events.length, markerCount:markers.length,
        nativeTimestamp:timestamp, externalBegin:before, externalEnd:after});
      return {nativeTimestampMicroseconds:timestamp, clockDomain, externalBeginMilliseconds:before,
        externalEndMilliseconds:after, epochOffsetMilliseconds:[before-timestamp/1000, after-timestamp/1000]};
    },
    close() { try { cancelPhases(); } finally { vm.close(); } },
  };
}
