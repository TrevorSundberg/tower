import {runToEnd, executeWasm} from './compiler-fixtures.mjs';

export function executeGuest(tower, source, pointerBytes = 4, fast = false) {
  const handle = tower.compile(source, {pointerBytes});
  try {
    if (fast) tower.useFast(handle);
    let result, output = '';
    do {
      result = tower.execute(handle, 100000);
      output += result.output;
    } while (result.status === 'executing');
    return {...result, output, foundation: result.status === 'done' ? tower.foundation(handle).source : undefined};
  } finally { tower.destroyExecution(handle); }
}

export function formatGuest(tower, source) {
  const handle = tower.create(source);
  try { return {...runToEnd(tower, handle).end, formatted:tower.format(handle)}; }
  finally { tower.destroy(handle); }
}

export async function engineRows(tower, llvm, source) {
  const rows = [];
  let canonical;
  for (const pointerBytes of [4, 8]) for (const fast of [false, true]) {
    const direct = executeGuest(tower, source, pointerBytes, fast);
    if (direct.foundation === undefined) throw new Error(direct.error);
    canonical = direct.foundation;
    const replay = executeGuest(tower, canonical, pointerBytes, fast);
    rows.push({...direct, pointerBytes, fast, 'replay status':replay.status, 'replay output':replay.output,
      reparsed:replay.foundation, hasLLVM:!!llvm});
  }
  if (llvm) for (const [input, optimize] of [[source, false], [source, true], [canonical, true]]) {
    const compiled = llvm.compile(input, {optimize});
    if (compiled.status !== 'compiled') throw new Error(compiled.error);
    rows.push({...await executeWasm(compiled), compiled:compiled.status});
  }
  return rows;
}
