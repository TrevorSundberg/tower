import {test} from 'node:test';
import {openObservations} from './browser_observations.mjs';
import {executeSteps, foundationRoundtrip} from './language_engine_host.mjs';
import {readFileSync} from 'node:fs';
import {fixtureSource, guestString, runLLVM, openLLVM, openTower} from './compiler_test_host.mjs';

const tower = await openTower();
const fixture = path => fixtureSource('.tower/tests/' + path + '.tower');
function golden(path) {
  return readFileSync(new URL('../../scaffolding/tests/' + path + '.expected.txt', import.meta.url),
    'utf8').replaceAll('\r\n', '\n');
}
let llvm;
const check = await openObservations({}, {
  defer_roundtrip(context, key, width, fast, replayFast, budget, limit) {
    const path = guestString(context, key);
    const rows = foundationRoundtrip(tower, fixture(path), Number(width), fast, replayFast, Number(budget), Number(limit));
    rows[0].expected = golden(path);
    return rows;
  },
  async defer_link(context, key, optimize) {
    const path = guestString(context, key);
    llvm ??= await openLLVM();
    return [{...await runLLVM(llvm, fixture(path), {optimize:Boolean(optimize)}), expected:golden(path)}];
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

function register(title, entry, options = {}) {
  test(title, options, () => check('compiler/semantic_defer_test/' + entry));
}

register('defer preserves scope, exit order, return snapshots and captured bindings through Foundation', 'roundtrip');
register('defer agrees with raw and optimized LLVM/Wasm', 'llvm', {skip:!!process.env.TOWER_INTERPRETER_ONLY});
register('defer rejects escaping cleanup control flow and unavailable lexical bindings', 'diagnostics');
register('traps stop execution without unwinding and deferred traps preserve definite termination', 'traps');
register('Foundation retains defer as an ordinary identifier', 'identifier');
register('defer completion retains source bindings and cleanup control-flow scope', 'completion');
