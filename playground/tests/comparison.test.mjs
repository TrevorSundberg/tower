import {test} from 'node:test';
import {readFile} from 'node:fs/promises';
import {loadTower} from '../src/tower-host.mjs';
import {compare_results} from './comparison_host.mjs';
import {caseRoster, runSelectedTest} from './selected_test.mjs';

test('comparison waits for both terminal results and includes observable traps and truncation', async context => {
  const read = path => readFile(new URL(path, import.meta.url), 'utf8');
  const roster = caseRoster('../src/comparison_browser_cases.tower');
  const modules = ['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower',
    'library/testing', 'backend/text', 'library/vector', 'tests/browser_comparison'];
  const builtins = Object.fromEntries(await Promise.all(modules.map(async name =>
    [name, await read('../../scaffolding/' + name + '.tower')])));
  const bytes = await readFile(process.env.TOWER_TEST_WASM ||
    new URL('../../build/browser-wasi/tower.wasm', import.meta.url));
  const host = await loadTower(bytes, undefined, builtins.foundation, undefined, builtins.bedrock, {
    tower:builtins.tower, builtins, threads:{capacity:1}, imports:{compare_results, ...roster.imports},
  });
  try {
    const {entry, chunks, suffix} = roster.single(host, context.name);
    const files = [{path:entry, text:await read('../../' + entry)}];
    runSelectedTest(host, entry, chunks, {files, suffix});
  } finally { host.close(); }
});
