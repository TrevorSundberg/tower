// Both inference suites drive their own project images and borrow one record
// at a time from the separate assertion guest.
import {readFile} from 'node:fs/promises';
import {executeWasm} from './compiler-fixtures.mjs';
import {fixtureSource} from './compiler_test_host.mjs';

export const source = path => fixtureSource('.tower/tests/' + path + '.tower');
export const expected = path => readFile(new URL('../../scaffolding/tests/' + path + '.expected', import.meta.url));

export function readInference(context, record, key, dest, capacity) {
  let value = Object.hasOwn(record, key) ? record[key] : key.split('.').reduce((row, field) => row?.[field], record);
  if (typeof value === 'boolean') value = JSON.stringify(value);
  const bytes = typeof value === 'string' ? Buffer.from(value) : value;
  if (!(bytes instanceof Uint8Array)) return -1;
  if (dest && bytes.length <= Number(capacity)) context.memory().set(bytes, Number(dest));
  return bytes.length;
}

export function portable(tower, text, width, fast) {
  if (typeof text !== 'string') return;
  const handle = tower.compile(text, {pointerBytes:width});
  try {
    if (fast) {
      try { tower.useFast(handle); }
      catch (error) {
        const result = tower.execute(handle, 0);
        if (result.status === 'error') return result;
        throw error;
      }
    }
    let output = '', outputTruncated = false, result;
    do {
      result = tower.execute(handle, 100_000);
      if (outputTruncated === false) outputTruncated = result.outputTruncated;
      if (typeof result.output !== 'string') output = undefined;
      else if (output !== undefined) output += result.output;
    } while (fast !== undefined && result.status === 'executing');
    const foundation = result.status === 'done' ? tower.foundation(handle) : undefined;
    return {...result, output, outputTruncated, foundation:foundation?.source, formatError:foundation?.error ?? ''};
  } finally { tower.destroyExecution(handle); }
}

export function roundtrip(tower, text, width, fast) {
  const direct = portable(tower, text, width, fast);
  return {direct, replay:portable(tower, direct?.foundation, width, fast)};
}

export async function llvmRuns(llvm, text, foundation) {
  async function run(source) {
    if (typeof source !== 'string') return;
    const compiled = llvm.compile(source);
    const execution = compiled?.wasm && await executeWasm(compiled);
    return {...execution, compilation:compiled?.status, compileTruncated:compiled?.outputTruncated ?? false};
  }
  return {sourceWasm:await run(text), foundationWasm:await run(foundation)};
}
