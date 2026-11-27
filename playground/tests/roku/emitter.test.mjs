import {caseRoster} from '../selected_test.mjs';
import {readFile} from 'node:fs/promises';
import {openLLVM, openTower} from '../compiler_test_host.mjs';
import {resultImports} from '../engine_result.mjs';
import {copyText, guestString} from '../guest_text.mjs';
import {copyOutput, openRokuTests, rokuOptions} from './test_host.mjs';

const idioms = JSON.parse(await readFile(new URL('../../../scaffolding/tests/llvm-scalar-idioms.json', import.meta.url)));
const tower = await openTower();
const llvm = await openLLVM();

let result;
// Keep subject handles in a separate reactor so the live-node check sees
// exactly the application state. Release them even when a Tower assertion traps.
const handles = new Set();
function release(handle) { tower.destroyExecution(handle); handles.delete(handle); }
const roster = caseRoster('roku/roku_cases.tower');
const {probe, check} = await openRokuTests('emitter.tower', {
  ...roster.imports,
  ...resultImports(() => result),
  roku_create(ctx, source, pointerBytes) {
    const handle = tower.compile(guestString(ctx, source), {pointerBytes});
    handles.add(handle);
    result = tower.execute(handle, 0);
    return handle;
  },
  roku_release: (_, handle) => release(handle),
  roku_foundation: (ctx, handle) => copyText(ctx, tower.foundation(handle).source),
  roku_optimize(ctx, canonical, optimize) {
    result = llvm.compile(guestString(ctx, canonical), {emit:'foundation', target:'wasm32-unknown-unknown', optimize:Boolean(optimize)});
  },
  roku_emit: (ctx, handle, comments) => copyText(ctx, tower.rokuSource(handle, {comments:Boolean(comments)})),
  roku_emit_error(ctx, handle) {
    try { tower.rokuSource(handle); }
    catch (error) { return copyText(ctx, error.message); }
    return 0;
  },
  roku_run(_, handle) { result = tower.execute(handle, 2_000_000); },
  roku_stdout: (ctx, size) => copyOutput(ctx, result.output, size),
  roku_live_nodes: () => tower.exports.tw_live_nodes(),
  roku_idiom_count: () => idioms.length,
  roku_idiom_name: (ctx, index) => copyText(ctx, idioms[index][0]),
  roku_idiom_source: (ctx, index) => copyText(ctx, idioms[index][1]),
  roku_idiom_expected: (ctx, index, size) => copyOutput(ctx, idioms[index][2], size),
});

roster.register(probe, 'emitter', async (entry, stepBudget, moduleEntry) => {
  if (moduleEntry) tower.configureModules({entry:moduleEntry});
  try { await check(entry, stepBudget); }
  finally {
    try { for (const handle of handles) release(handle); }
    finally { if (moduleEntry) tower.configureModules({entry:'input.tower'}); }
  }
}, rokuOptions);
