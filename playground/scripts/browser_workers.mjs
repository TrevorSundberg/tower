// Transport the observed Chromium receipt to an ordinary selected Tower test.
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {loadTower} from '../src/tower-host.mjs';
import {guestString, copyText} from '../tests/guest_text.mjs';
import {runSelectedTest} from '../tests/selected_test.mjs';

export async function openBrowserChecks(compilerBytes) {
  const image = process.env.TOWER_TEST_WASM ? await readFile(process.env.TOWER_TEST_WASM) :
    compilerBytes ?? await readFile(new URL('../../build/browser-wasi/tower.wasm', import.meta.url));
  const modules = ['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower',
    'library/testing', 'library/test_data', 'backend/text', 'library/vector'];
  const builtins = Object.fromEntries(await Promise.all(modules.map(async name =>
    [name, await readFile(new URL('../../scaffolding/'+name+'.tower', import.meta.url), 'utf8')])));
  const entry = 'browser_workers.tower';
  const files = await Promise.all([entry, 'browser_workers_lifecycle_test.tower', 'browser_workers_results_test.tower'].map(async path =>
    ({path, text:await readFile(new URL(path, import.meta.url), 'utf8')})));
  let observation;
  const field = (ctx, key) => observation[guestString(ctx, key)];
  const flag = value => {
    if (typeof value !== 'boolean') throw new Error('Missing or invalid boolean observation');
    return value;
  };
  const imports = {
    observed_count(ctx, key) {
      const count = field(ctx, key);
      if (!Number.isSafeInteger(count) || count < 0) throw new Error('Invalid count for '+guestString(ctx, key));
      return count;
    },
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
  return {
    sha256:createHash('sha256').update(image).digest('hex'),
    run(name, receipt) {
      observation = receipt;
      try { runSelectedTest(vm, entry, 2048, {files, suffix:'_'+name+'_test.tower'}); }
      finally { observation = undefined; }
    },
    close:() => vm.close(),
  };
}
