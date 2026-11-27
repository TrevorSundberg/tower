import { after, test } from 'node:test';
import {readFile} from 'node:fs/promises';
import {loadTower} from '../src/tower-host.mjs';
import {browserTargetImports} from './browser_target_host.mjs';
import {runSelectedTest} from './selected_test.mjs';
import {guestString} from './guest_text.mjs';
import {moduleText, selectedCases} from './module_case_host.mjs';
import { inferBrowserTarget, detectBrowserTarget } from '../src/browser-target.mjs';
import { targets, targetChoices, savedTargetSelection, targetSelectionKey, targetInputs, linkInputsForTarget } from '../src/targets.mjs';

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

for (const name of caseNames) test('browser target: '+name, async () => {
  host ??= await openTargetTests();
  const entry = directory + name.toLowerCase().replaceAll(/[^a-z0-9]+/g, '_') + '_test.tower';
  // Each explicit entry owns one test. The browser target itself is an ES module.
  const files = await Promise.all([file(entry), file(directory + 'check.tower')]);
  runSelectedTest(host, entry, 1, {files, suffix:'_browser_test.tower'});
});

let response, requested, pending;
const check = selectedCases('target_cases', {
  detect(ctx, platform, mode, timeout) {
    const hints = [
      undefined, () => Promise.reject(Error('denied')), () => new Promise(() => {}),
      async () => ({architecture:'arm',bitness:'64'}),
    ];
    pending = detectBrowserTarget({platform:guestString(ctx, platform),
      userAgentData:{getHighEntropyValues:hints[mode]}}, timeout).then(result => { response = result; });
  },
  strong_match(ctx, nav, hints) {
    const result = inferBrowserTarget(JSON.parse(guestString(ctx, nav)), JSON.parse(guestString(ctx, hints)));
    return moduleText(ctx, JSON.stringify(result.strongMatch));
  },
  saved(ctx, key, value, deny) {
    const storageKey = key ? guestString(ctx, key) : targetSelectionKey;
    const data = guestString(ctx, value);
    response = savedTargetSelection({getItem(name) {
      if (deny) throw Error('denied');
      return name === storageKey ? data : null;
    }});
  },
  saved_json:ctx => moduleText(ctx, JSON.stringify(response)),
  enabled_entries:ctx => moduleText(ctx, JSON.stringify(Object.entries(response).filter(([,enabled]) => enabled))),
  saved_field:(ctx, name) => moduleText(ctx, JSON.stringify(response[guestString(ctx, name)])),
  all_native:ctx => moduleText(ctx, JSON.stringify(Object.fromEntries(Object.keys(targets).map(key => [key, true])))),
  choice_names:ctx => moduleText(ctx, JSON.stringify(Object.keys(targetChoices))),
  result_names:ctx => moduleText(ctx, JSON.stringify(Object.keys(response))),
  result_field:(ctx, name) => moduleText(ctx, response[guestString(ctx, name)]),
  request_inputs(ctx, profile) {
    requested = [];
    pending = targetInputs(targets[guestString(ctx, profile)] ?? {}, async path => {
      requested.push(path);
      return new Uint8Array([1]);
    }).then(result => { response = result; }, error => { response = {error:error.message}; });
  },
  requested_paths:ctx => moduleText(ctx, JSON.stringify(requested)),
  link_inputs(ctx, values, profile) {
    response = linkInputsForTarget(JSON.parse(guestString(ctx, values)), guestString(ctx, profile));
  },
  target_pending:() => Boolean(pending),
}, async () => {
  try { await pending; } finally { pending = undefined; }
});

test('denied, absent and stalled client hints fall back promptly',
  () => check('fallback'));
test('client hints improve independently inferred architecture',
  () => check('hints'));
test('saved native selections persist with Wasm enabled while pre-fix selections are ignored',
  () => check('saved'));
test('detected marker requires explicit OS and architecture without fallback assumptions',
  () => check('marker'));
test('explicit profiles load only their runtime and scope uploaded link inputs',
  () => check('inputs'));
