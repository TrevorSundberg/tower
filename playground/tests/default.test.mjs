import {test} from 'node:test';
import {readFileSync} from 'node:fs';
import {fixtureSource, guestString, openTower, openLLVM} from './compiler_test_host.mjs';
import {copyText} from './guest_text.mjs';
import {openObservations} from './browser_observations.mjs';
import {engineRequests, executeGuest} from './language_engine_host.mjs';

const tower = await openTower();
const llvm = process.env.TOWER_INTERPRETER_ONLY ? null : await openLLVM();
const root = 'tests/default_inputs/';
const check = await openObservations({
  default_golden(context, path) {
    const name = guestString(context, path);
    if (!/^tests\/(?:[a-z_]+\/)*[a-z_]+$/.test(name)) throw new Error('Invalid default fixture ' + name);
    const file = new URL('../../scaffolding/' + name + '.expected.txt', import.meta.url);
    return copyText(context, readFileSync(file, 'utf8').replaceAll('\r\n', '\n'));
  },
}, {
  ...engineRequests(tower, llvm),
  default_reject(context, key) {
    const name = guestString(context, key);
    return [{name, ...executeGuest(tower, fixtureSource('.tower/' + root + 'invalid/' + name + '.tower'))}];
  },
}, 100_000);

function register(title, entry) {
  test(title, () => check(root + 'browser/' + entry));
}

register('default uses exact contextual and explicit scalar types', 'scalars');
register('aggregate defaults initialize complete target storage including padding and nested arrays', 'aggregate');
register('reset evaluates a destination once and preserves surrounding effects and deferred cleanup', 'reset');
register('generic inference and ordinary compile-time execution share default semantics', 'generics');
register('default values support ordinary struct copies and staged scalar results', 'struct_values');
register('default diagnoses missing types and incompatible conversions', 'diagnostics');
register('formatting preserves default syntax and Foundation keeps its ordinary identifier', 'format');
