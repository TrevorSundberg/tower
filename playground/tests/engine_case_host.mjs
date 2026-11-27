// Drive real compiler requests from a separate assertion VM. Host handles are
// reclaimed even if a trapping assertion bypasses the guest's lexical defers.
import {resultImports} from './engine_result.mjs';
import {after} from 'node:test';
import {readFileSync} from 'node:fs';
import {openLLVM, openTower, guestString} from './compiler_test_host.mjs';
import {executeWasm, runToEnd} from './compiler-fixtures.mjs';
import {moduleText} from './module_case_host.mjs';

const sources = new URL('../../scaffolding/', import.meta.url);
export async function engineSuite(select, {subject, loadLLVM = openLLVM} = {}) {
  const entry = 'input.tower';
  const tower = subject ?? await openTower();
  let llvm, pending, built, result;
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
      result = built = llvm.compile(source, options);
    })();
  }
  const check = select('engine_cases', {
    engine_file:read,
    engine_open:(ctx, text, pointerBytes) => keep(tower.compile(guestString(ctx, text), {pointerBytes})),
    engine_rebuild:(ctx, text) => keep(tower.compileFoundation(guestString(ctx, text))),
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
    },
    ...resultImports(() => result),
    engine_format(ctx, text) {
      const handle = tower.create(guestString(ctx, text));
      try {
        result = runToEnd(tower, handle).end;
        const formatted = tower.format(handle);
        result = {...result, formatted:formatted.source, formatError:formatted.error};
      } finally { tower.destroy(handle); }
    },
    engine_has_format_error:() => result.formatError !== undefined,
    engine_emit_default:(ctx, text) => emit(guestString(ctx, text), {}),
    engine_emit:(ctx, text, optimize) => emit(guestString(ctx, text), {optimize:Boolean(optimize)}),
    engine_wasm() {
      pending = executeWasm(built).then(run => { result = run; });
    },
    engine_pending:() => Boolean(pending),
  }, settle, ['session_test.tower']);
  after(() => llvm?.close?.());
  return async name => {
    tower.configureModules({entry});
    try { await check(name, 25000); }
    finally {
      try { await settle(); }
      finally {
        for (const handle of handles) close(handle);
        result = built = undefined;
      }
    }
  };
}
