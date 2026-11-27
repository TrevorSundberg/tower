import {caseRoster} from './selected_test.mjs';
import {openObservations} from './browser_observations.mjs';
import {executeSteps, foundationRoundtrip} from './language_engine_host.mjs';
import {readFileSync} from 'node:fs';
import {fixtureSource, guestString, runLLVM, openLLVM, openTower} from './compiler_test_host.mjs';

const directory = 'compiler/semantic_defer_test/';
const roster = caseRoster('../../scaffolding/' + directory + 'browser_cases.tower');
const tower = await openTower({imports:roster.imports});
const fixture = path => fixtureSource('.tower/tests/' + path + '.tower');
function golden(path) {
  return readFileSync(new URL('../../scaffolding/tests/' + path + '.expected.txt', import.meta.url),
    'utf8').replaceAll('\r\n', '\n');
}
let llvm;
const check = await openObservations({}, {
  defer_roundtrip(context, key, expectedKey, width, fast, replayFast, budget, limit) {
    const path = guestString(context, key);
    const rows = foundationRoundtrip(tower, fixture(path), Number(width), fast, replayFast, Number(budget), Number(limit));
    rows[0].expected = golden(guestString(context, expectedKey));
    return rows;
  },
  async defer_link(context, key, expectedKey, optimize) {
    const path = guestString(context, key);
    llvm ??= await openLLVM();
    return [{...await runLLVM(llvm, fixture(path), {optimize:Boolean(optimize)}), expected:golden(guestString(context, expectedKey))}];
  },
  defer_execute(context, path, fast, budget, limit) {
    const handle = tower.compile(fixture('defer_cases/' + guestString(context, path)));
    try { return [executeSteps(tower, handle, Number(budget), Number(limit), fast)]; }
    finally { tower.destroyExecution(handle); }
  },
  defer_complete(context, path, cursor) {
    const result = tower.complete(fixture('defer_cases/' + guestString(context, path)), Number(cursor));
    return [result, ...(result.options ?? [])];
  },
}, 100_000);

roster.register(tower, 'cases',
  (entry, chunks, suffix) => check(directory + entry, undefined, chunks, suffix),
  ({inputs: [backend]}) => ({skip: backend === 'llvm' && !!process.env.TOWER_INTERPRETER_ONLY}));
