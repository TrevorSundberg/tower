import { after, test } from 'node:test';
import {readFile} from 'node:fs/promises';
import {loadTower} from '../src/tower-host.mjs';
import {browserTargetImports} from './browser_target_host.mjs';
import {runSelectedTest} from './selected_test.mjs';
import {openObservations} from './browser_observations.mjs';
import {targetOperations} from './browser_target_operations.mjs';

const caseNames = [
  'unknown',
  'Windows fallback',
  'Windows x64',
  'Linux x64',
  'Linux fallback',
  'Linux ARM64',
  'Mac ambiguous Intel UA',
  'Mac x64 hints',
  'Mac ARM64 hints beat UA',
  'Mac hints beat touch heuristic',
  'hints supply OS separately',
  'Android is not desktop Linux',
  'iOS',
  'iPad desktop mode',
  'Chrome OS',
  '32-bit Linux is not x64',
  '32-bit ARM is not ARM64',
  '32-bit hints',
  'WoW64 supports x64',
  'Windows ARM unavailable',
];
const directory = 'playground/src/browser_target_cases/';
const read = path => readFile(new URL('../../' + path, import.meta.url), 'utf8');
const file = async path => ({path, text:await read(path)});

let host;
async function openTargetTests() {
  const modules = ['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower',
    'library/testing', 'backend/text', 'library/vector'];
  const builtins = Object.fromEntries(await Promise.all(modules.map(async name =>
    [name, await read('scaffolding/' + name + '.tower')])));
  const bytes = await readFile(process.env.TOWER_TEST_WASM ||
    new URL('../../build/browser-wasi/tower.wasm', import.meta.url));
  return loadTower(bytes, undefined, builtins.foundation, undefined, builtins.bedrock, {
    builtins, tower:builtins.tower, threads:{capacity:1}, imports:browserTargetImports(),
  });
}
after(() => host?.close());

const observe = await openObservations({}, targetOperations);

for (const name of caseNames) test('browser target: '+name, async () => {
  host ??= await openTargetTests();
  const entry = directory + name.toLowerCase().replaceAll(/[^a-z0-9]+/g, '_') + '_test.tower';
  // Each explicit entry owns one test. The browser target itself is an ES module.
  const files = await Promise.all([file(entry), file(directory + 'check.tower')]);
  runSelectedTest(host, entry, 1, {files, suffix:'_browser_test.tower'});
});

const check = name => observe('tests/browser_targets/' + name);
test('denied, absent and stalled client hints fall back promptly', () => check('fallback'));
test('client hints improve independently inferred architecture', () => check('architecture'));
test('saved native selections persist with Wasm enabled while pre-fix selections are ignored', () => check('saved'));
test('detected marker requires explicit OS and architecture without fallback assumptions', () => check('marker'));
test('explicit profiles load only their runtime and scope uploaded link inputs', () => check('profiles'));
