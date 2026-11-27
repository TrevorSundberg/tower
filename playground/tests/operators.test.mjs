import {caseRoster} from './selected_test.mjs';
import {readFileSync} from 'node:fs';
import {executeSteps, foundationRoundtrip} from './language_engine_host.mjs';
import {openObservations} from './browser_observations.mjs';
import {fixtureSource, guestString, runLLVM, openLLVM, openTower} from './compiler_test_host.mjs';

const directory = 'tests/operator_inputs/';
const roster = caseRoster('../../scaffolding/' + directory + 'browser_cases.tower');
const tower = await openTower({imports:roster.imports});
function trace(context, key) {
  const path = guestString(context, key);
  const source = fixtureSource('.tower/tests/' + path + '.tower');
  const golden = new URL('../../scaffolding/tests/' + path + '.expected', import.meta.url);
  return {source, expected:readFileSync(golden, 'utf8').replaceAll('\r\n', '\n')};
}

const check = await openObservations({}, {
  operator_roundtrip(context, key, width, fast, replayFast, budget, limit) {
    const {source, expected} = trace(context, key);
    const pointerBytes = Number(width);
    const [direct, replay] = foundationRoundtrip(tower, source, pointerBytes, fast, replayFast, Number(budget), Number(limit));
    return [{...direct, pointerBytes, fast:Boolean(fast), expected}, replay];
  },
  async operator_link(context, key, optimize) {
    const {source, expected} = trace(context, key);
    return [{expected, ...await runLLVM(await openLLVM(), source, {optimize:Boolean(optimize)})}];
  },
  operator_suite(context, path, budget, limit) {
    tower.configureModules({entry:guestString(context, path)});
    const handle = tower.compileTests();
    try { return [{...executeSteps(tower, handle, Number(budget), Number(limit)), tests:tower.testCount(handle)}]; }
    finally { tower.destroyExecution(handle); }
  },
  operator_execute(context, name, helperKey, budget) {
    const entry = '.tower/tests/' + guestString(context, name) + '.tower';
    const helper = guestString(context, helperKey);
    const handle = tower.compileFiles([entry, helper].map(path => ({path, text:fixtureSource(path)})));
    try { return [tower.execute(handle, Number(budget))]; }
    finally { tower.destroyExecution(handle); }
  },
}, 100_000);

roster.register(tower, 'cases',
  (entry, chunks, suffix) => check(directory + entry, undefined, chunks, suffix),
  ({inputs: [backend]}) => ({skip: backend === 'llvm' && !!process.env.TOWER_INTERPRETER_ONLY}));
