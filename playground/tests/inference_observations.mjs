// The assertion reactor selects the inputs. Copy only the requested bytes
// between its memory and the independent parser, interpreter and LLVM host.
import {readFileSync} from 'node:fs';
import {caseRoster} from './selected_test.mjs';
import {files} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openLLVM, openTower, runLLVM} from './compiler_test_host.mjs';
import {openObservations} from './browser_observations.mjs';
import {executeSteps} from './language_engine_host.mjs';
import {formatGuest} from './formatter_host.mjs';
import {copyText} from './guest_text.mjs';

export async function openInference(directory) {
  const root = 'compiler/' + directory + '/';
  const roster = caseRoster('../../scaffolding/' + root + 'browser_cases.tower');
  const tower = await openTower({imports:roster.imports});
  const llvm = process.env.TOWER_INTERPRETER_ONLY ? null : await openLLVM();
  let record;
  function withProgram(text, width, read) {
    const handle = tower.compile(text, {pointerBytes:Number(width)});
    try { return read(handle); }
    finally { tower.destroyExecution(handle); }
  }
  const check = await openObservations({
    inference_has_llvm: () => Boolean(llvm),
    inference_source: (context, path) => copyText(context, fixtureSource('.tower/tests/' + guestString(context, path) + '.tower')),
    inference_golden(context, path) {
      const name = guestString(context, path);
      if (!/^(?:[a-z0-9_]+\/)*[a-z0-9_]+$/.test(name)) throw new Error('Invalid inference golden ' + name);
      record.expected = readFileSync(new URL('../../scaffolding/tests/' + name + '.expected', import.meta.url));
    },
    inference_read(context, name, dest, capacity) {
      const key = guestString(context, name);
      let value = key.split('.').reduce((row, field) => row?.[field], record);
      if (typeof value === 'boolean') value = JSON.stringify(value);
      const bytes = typeof value === 'string' ? Buffer.from(value) : value;
      if (!(bytes instanceof Uint8Array)) return -1;
      if (dest && bytes.length <= Number(capacity)) context.memory().set(bytes, Number(dest));
      return bytes.length;
    },
    inference_run(context, name, source, width, fast, drain) {
      const result = withProgram(guestString(context, source), width, handle => {
        const run = executeSteps(tower, handle, 100_000, drain ? Infinity : 1, Boolean(fast));
        const canonical = run.status === 'done' ? tower.foundation(handle) : undefined;
        return {...run, foundation:canonical?.source, formatError:canonical?.error ?? ''};
      });
      record[guestString(context, name)] = result;
      return typeof result.errorOffset === 'number' ? result.errorOffset : NaN;
    },
    inference_format(context, source) {
      const {formatted, status, outputTruncated} = formatGuest(tower, guestString(context, source));
      Object.assign(record, {formatted:formatted.source, parse:status, parseTruncated:outputTruncated ?? false,
        formatError:formatted.error !== undefined});
    },
    inference_complete(context, source, offset) {
      const completion = tower.complete(guestString(context, source), Number(offset));
      record.completionError = completion.error !== undefined;
      record['completion labels'] = completion.options?.map(option => '\n' + option.label + '\n').join('');
    },
    inference_canonical(context, source, width) {
      const canonical = withProgram(guestString(context, source), width, handle => tower.foundation(handle));
      Object.assign(record, {Foundation:canonical.source, formatError:canonical.error ?? ''});
    },
    inference_reject(context, source, width) {
      const result = withProgram(guestString(context, source), width, handle => tower.execute(handle, 100_000));
      Object.assign(record, result);
      return typeof result.steps === 'number' ? result.steps : NaN;
    },
    inference_compile(context, source) {
      const compiled = llvm.compile(guestString(context, source));
      record['LLVM status'] = compiled.status;
      record['LLVM error'] = compiled.error;
    },
  }, {
    async inference_link(context, name, source) {
      const slot = guestString(context, name);
      record[slot] = await runLLVM(llvm, guestString(context, source));
      return [];
    },
  }, 100_000, files.filter(({path}) => path.startsWith('.tower/' + root) ||
    path === '.tower/compiler/semantic_types_test/observations.tower' ||
    path.startsWith('.tower/library/') || path === '.tower/backend/text.tower'));

  roster.register(tower, 'cases', async (entry, chunks, suffix) => {
    record = {};
    try { await check(root + entry, undefined, chunks, suffix); }
    finally { record = undefined; }
  });
}
