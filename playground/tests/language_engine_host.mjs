import {fixtureSource, guestString, runLLVM} from './compiler_test_host.mjs';
import {formatGuest} from './formatter_host.mjs';

// Keep a missing chunk or flag visible to the checker across subsequent steps.
export function executeSteps(tower, handle, budget, limit = Infinity, fast = false) {
  if (fast) {
    try { tower.useFast(handle); }
    catch (error) {
      const result = tower.execute(handle, 0);
      if (result.status === 'error') return result;
      throw error;
    }
  }
  let result, output = '', outputTruncated = false;
  for (let step = 0; step < limit; ++step) {
    result = tower.execute(handle, budget);
    if (typeof result.output !== 'string') output = undefined;
    else if (output !== undefined) output += result.output;
    if (outputTruncated === false) outputTruncated = result.outputTruncated;
    if (result.status !== 'executing') break;
  }
  return {...result, output, outputTruncated};
}

export function foundationFields(result) {
  return {foundation:result?.error === undefined ? result?.source : undefined, foundationError:result?.error};
}

export function executeGuest(tower, source, pointerBytes = 4, fast = false) {
  if (typeof source !== 'string') return;
  const handle = tower.compile(source, {pointerBytes});
  try {
    const result = executeSteps(tower, handle, 100000, Infinity, fast);
    const canonical = result.status === 'done' ? tower.foundation(handle) : undefined;
    return {...result, ...foundationFields(canonical)};
  } finally { tower.destroyExecution(handle); }
}

// Defer and operators replay through the dedicated Foundation entry point.
export function foundationRoundtrip(tower, source, pointerBytes, fast, replayFast, budget, limit) {
  function run(handle, useFast) {
    try {
      const result = executeSteps(tower, handle, budget, limit, useFast);
      return {...result, ...foundationFields(result.status === 'done' ? tower.foundation(handle) : undefined)};
    } finally { tower.destroyExecution(handle); }
  }
  const direct = run(tower.compile(source, {pointerBytes}), fast);
  const replay = typeof direct.foundation === 'string' ? run(tower.compileFoundation(direct.foundation), replayFast) : undefined;
  return [direct, replay];
}

// Each operation appends the observation of one guest-selected request.
export function engineRequests(tower, llvm) {
  const fixture = (context, path) => fixtureSource('.tower/' + guestString(context, path) + '.tower');
  let canonical;
  return {
    engine_run(context, path, pointerBytes, fast, replay) {
      const input = replay ? canonical : fixture(context, path);
      const result = executeGuest(tower, input, Number(pointerBytes), Boolean(fast));
      if (!replay) canonical = result.foundation;
      return [{...result, pointerBytes:Number(pointerBytes), fast:Boolean(fast), hasLLVM:!!llvm}];
    },
    async engine_link(context, path, replay, optimize) {
      const input = replay ? canonical : fixture(context, path);
      return [await runLLVM(llvm, input, {optimize:Boolean(optimize)})];
    },
    engine_format(context, source, identifier) {
      return formatRows(tower, fixture(context, source), fixture(context, identifier));
    },
  };
}

export function formatRows(tower, source, identifier) {
  function format(input) {
    if (typeof input !== 'string') return;
    const {formatted, ...parse} = formatGuest(tower, input);
    return {...parse, ...foundationFields(formatted)};
  }
  const first = format(source);
  const formatted = first.status === 'done' ? first.foundation : undefined;
  return [first, format(formatted), executeGuest(tower, formatted), executeGuest(tower, identifier)];
}
