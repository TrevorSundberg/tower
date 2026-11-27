// Drive real compiler requests from a separate assertion VM. Host handles are
// reclaimed even if a trapping assertion bypasses the guest's lexical defers.
import {after} from 'node:test';
import {readFileSync} from 'node:fs';
import {fixtureSource, openLLVM, openTower, guestString} from './compiler_test_host.mjs';
import {executeWasm, files, runToEnd} from './compiler-fixtures.mjs';
import {moduleText, selectedCases} from './module_case_host.mjs';
import {numberField} from './parser_observations.mjs';

const sources = new URL('../../scaffolding/', import.meta.url);
export async function engineSuite({subject, llvmHost, loadLLVM = openLLVM, freshLLVM = false, entry = 'input.tower', support = [], bindings, wasmImports,
  compile = (host, source, options) => host.compile(source, options), onOutput} = {}) {
  const tower = subject ?? await openTower();
  let llvm = llvmHost, pending, built, result, replacedFiles = false;
  const handles = new Set();
  const keep = handle => { handles.add(handle); return handle; };
  const close = handle => { tower.destroyExecution(handle); handles.delete(handle); };
  const read = (ctx, ptr) => {
    const path = guestString(ctx, ptr);
    if (!/^(?:[a-z0-9_]+\/)*[a-z0-9_]+\.(?:tower|expected(?:\.txt)?)$/.test(path))
      throw new Error('Invalid compiler fixture path ' + path);
    const text = readFileSync(new URL(path, sources), 'utf8');
    return moduleText(ctx, path.endsWith('.tower') ? text : text.replaceAll('\r\n', '\n'));
  };
  async function settle() {
    try { await pending; }
    finally { pending = undefined; }
  }
  function emit(source, options) {
    pending = (async () => {
      if (!llvm) {
        llvm = await loadLLVM();
        llvm.configureModules({entry});
      }
      result = built = await compile(llvm, source, options);
    })();
  }
  const check = selectedCases('engine_cases', {
    engine_file:read,
    engine_open:(ctx, text, pointerBytes) => keep(tower.compile(guestString(ctx, text), {pointerBytes})),
    engine_rebuild:(ctx, text) => keep(tower.compileFoundation(guestString(ctx, text))),
    engine_open_pair(ctx, first, second) {
      const pair = [first, second].map(ptr => {
        const path = guestString(ctx, ptr);
        return {path, text:fixtureSource('.tower/' + path)};
      });
      replacedFiles = true;
      return keep(tower.compileFiles(pair));
    },
    engine_foundation:(ctx, handle) => moduleText(ctx, tower.foundation(handle).source),
    engine_fast:(_, handle) => tower.useFast(handle),
    engine_close:(_, handle) => close(handle),
    engine_run(_, handle, budget, limit) {
      let output = '', truncated = false, turns = 0;
      do {
        result = tower.execute(handle, budget);
        output += result.output;
        truncated ||= result.outputTruncated;
      } while (++turns < limit && result.status === 'executing');
      result = {...result, output, outputTruncated:truncated};
      onOutput?.(output);
    },
    engine_field:(ctx, name) => moduleText(ctx, result[guestString(ctx, name)]),
    engine_steps:() => numberField(result.steps),
    engine_offset:() => numberField(result.errorOffset),
    engine_truncated:() => result.outputTruncated,
    engine_discover(ctx, path) {
      tower.configureModules({entry:guestString(ctx, path)});
      return keep(tower.compileTests());
    },
    engine_test_count:(_, handle) => tower.testCount(handle),
    engine_format(ctx, text) {
      const handle = tower.create(guestString(ctx, text));
      try {
        result = runToEnd(tower, handle).end;
        const formatted = tower.format(handle);
        result = {...result, formatted:formatted.source, formatError:formatted.error};
      } finally { tower.destroy(handle); }
    },
    engine_has_format_error:() => result.formatError !== undefined,
    engine_has_llvm:() => !process.env.TOWER_INTERPRETER_ONLY,
    engine_emit:(ctx, text, optimize) => emit(guestString(ctx, text), {optimize:Boolean(optimize)}),
    engine_emit_default:(ctx, text) => emit(guestString(ctx, text), {}),
    engine_emit_foundation:(ctx, text, target, optimize) =>
      emit(guestString(ctx, text), {emit:'foundation', target:guestString(ctx, target), optimize:Boolean(optimize)}),
    engine_wasm() {
      pending = executeWasm(built, undefined, {imports:wasmImports}).then(run => {
        result = run;
        onOutput?.(run.output);
      });
    },
    engine_pending:() => Boolean(pending),
    ...bindings?.(() => result),
  }, settle, ['session_test.tower', ...support]);
  after(() => llvm?.close?.());
  return async name => {
    tower.configureModules({entry});
    try { await check(name, 25000); }
    finally {
      try { await settle(); }
      finally {
        for (const handle of handles) close(handle);
        result = built = undefined;
        if (freshLLVM) { llvm?.close?.(); llvm = undefined; }
        // compileFiles replaces the entire module set for this subject.
        if (replacedFiles) tower.configureModules({entry, files});
        replacedFiles = false;
      }
    }
  };
}
