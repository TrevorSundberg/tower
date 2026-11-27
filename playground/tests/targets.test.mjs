import {after} from 'node:test';
import {readFile} from 'node:fs/promises';
import {loadTower} from '../src/tower-host.mjs';
import {browserTargetImports} from './browser_target_host.mjs';
import {caseRoster, runSelectedTest} from './selected_test.mjs';
import {openObservations} from './browser_observations.mjs';
import {targetOperations} from './browser_target_operations.mjs';

const roster = caseRoster('../src/browser_target_cases/browser_cases.tower');
const directory = 'playground/src/browser_target_cases/';
const read = path => readFile(new URL('../../' + path, import.meta.url), 'utf8');
const file = async path => ({path, text:await read(path)});

async function openTargetTests() {
  const modules = ['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower',
    'library/testing', 'backend/text', 'library/vector'];
  const builtins = Object.fromEntries(await Promise.all(modules.map(async name =>
    [name, await read('scaffolding/' + name + '.tower')])));
  const bytes = await readFile(process.env.TOWER_TEST_WASM ||
    new URL('../../build/browser-wasi/tower.wasm', import.meta.url));
  return loadTower(bytes, undefined, builtins.foundation, undefined, builtins.bedrock, {
    builtins, tower:builtins.tower, threads:{capacity:1}, imports:{...browserTargetImports(), ...roster.imports},
  });
}
const host = await openTargetTests();
after(() => host.close());

const observe = await openObservations({}, targetOperations);

roster.register(host, 'fixtures', async (name, chunks, suffix) => {
  const entry = directory + name;
  const files = await Promise.all([file(entry), file(directory + 'check.tower')]);
  runSelectedTest(host, entry, chunks, {files, suffix});
});
roster.register(host, 'observations', (entry, chunks, suffix) => observe(entry, undefined, chunks, suffix));
