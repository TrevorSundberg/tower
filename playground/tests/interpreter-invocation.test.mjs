import {after} from 'node:test';
import {readFile, readdir} from 'node:fs/promises';
import {loadTower} from '../src/tower-host.mjs';
import {caseRoster, runSelectedTest} from './selected_test.mjs';

// The registration owners import only the assertions. The reactor supplies the three kernel implementations.
const roster = caseRoster('../../scaffolding/tests/kernel_checks/browser_cases.tower');
const source = name => readFile(new URL('../../scaffolding/' + name + '.tower', import.meta.url), 'utf8');
const builtins = Object.fromEntries(await Promise.all(['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower']
  .map(async name => [name, await source(name)])));
const root = 'tests/kernel_checks/';
const companions = (await readdir(new URL('../../scaffolding/' + root, import.meta.url)))
  .filter(name => name.endsWith('_test.tower')).map(name => root + name.slice(0, -'_test.tower'.length));
const files = await Promise.all(['library/testing', 'tests/interpreter_invocation_test', 'tests/semantic_world_test',
  ...companions.flatMap(owner => [owner, owner + '_test']),
].map(async name => ({path:'.tower/' + name + '.tower', text:await source(name)})));

const bytes = await readFile(process.env.TOWER_TEST_WASM ||
  new URL('../../build/browser-wasi/tower.wasm', import.meta.url));
const tower = await loadTower(bytes, undefined, builtins.foundation, undefined, builtins.bedrock, {
  tower:builtins.tower, builtins, project:{files}, imports:{
    ...roster.imports,
    interpreter_invocation_tests: (_, width) => tower.exports.interpreter_invocation_tests(width),
    semantic_world_tests: (_, width) => tower.exports.semantic_world_tests(width),
    semantic_stage_tests: () => tower.exports.semantic_stage_tests(),
  },
});
after(() => tower.close());

roster.register(tower, 'cases', (entry, chunks, suffix) =>
  runSelectedTest(tower, '.tower/' + root + entry, chunks, {suffix}));
