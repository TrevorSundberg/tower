import {caseRoster} from './selected_test.mjs';
import {readFileSync} from 'node:fs';
import {fixtureSource, guestString, openTower, openLLVM} from './compiler_test_host.mjs';
import {copyText} from './guest_text.mjs';
import {openObservations} from './browser_observations.mjs';
import {engineRequests, executeGuest} from './language_engine_host.mjs';

const root = 'tests/default_inputs/';
const directory = root + 'browser/';
const roster = caseRoster('../../scaffolding/' + directory + 'browser_cases.tower');
const tower = await openTower({imports:roster.imports});
const llvm = process.env.TOWER_INTERPRETER_ONLY ? null : await openLLVM();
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

roster.register(tower, 'cases', (entry, chunks, suffix) => check(directory + entry, undefined, chunks, suffix));
