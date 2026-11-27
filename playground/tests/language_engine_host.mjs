import {runLLVM} from './compiler_test_host.mjs';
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

export async function engineRows(tower, llvm, source) {
  const rows = [];
  let canonical;
  for (const pointerBytes of [4, 8]) for (const fast of [false, true]) {
    const direct = executeGuest(tower, source, pointerBytes, fast);
    canonical = direct.foundation;
    rows.push({...direct, pointerBytes, fast, hasLLVM:!!llvm}, executeGuest(tower, canonical, pointerBytes, fast));
  }
  if (llvm) for (const [input, optimize] of [[source, false], [source, true], [canonical, true]]) {
    rows.push(await runLLVM(llvm, input, {optimize}));
  }
  return rows;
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
