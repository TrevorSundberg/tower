import {readFile} from 'node:fs/promises';
import {loadTower as loadChecks} from '../src/tower-host.mjs';
import {selectedTestSteps} from './selected_test.mjs';

export async function selectedCompilerThreadTest(name, imports, {settle, image} = {}) {
  const entry = 'compiler_threads.tower', suffix = '_' + name + '_test.tower';
  const files = await Promise.all([entry, 'compiler_threads' + suffix].map(async path =>
    ({path, text:await readFile(new URL(path, import.meta.url), 'utf8')})));
  const modules = ['bedrock','foundation_syntax','types','foundation','tower','library/testing','library/test_data','backend/text','library/vector'];
  const builtins = Object.fromEntries(await Promise.all(modules.map(async path =>
    [path, await readFile(new URL('../../scaffolding/' + path + '.tower', import.meta.url), 'utf8')])));
  image ??= await readFile(process.env.TOWER_TEST_WASM || 'build/browser-wasi/tower.wasm');
  const checks = await loadChecks(image, undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower:builtins.tower, builtins, imports, threads:{capacity:1}});
  try {
    for (const _ of selectedTestSteps(checks, entry, 65536, {files, suffix}, 2048)) {
      if (settle) await settle();
    }
  } finally { checks.close(); }
}
