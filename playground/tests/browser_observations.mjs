import {readFileSync} from 'node:fs';
import {copyText} from './guest_text.mjs';
import {selectedTestSteps} from './selected_test.mjs';
import {openTower, guestString, runSelectedTest} from './compiler_test_host.mjs';

// Preserve array order and compare object properties by name across host calls.
export function observationJSON(value) {
  return JSON.stringify(value, (_name, item) =>
    item && typeof item === 'object' && !Array.isArray(item)
      ? Object.fromEntries(Object.keys(item).sort().map(key => [key, item[key]]))
      : item);
}

// One invocation owns the rows until its selected Tower declaration finishes.
// Copy counted bytes, including embedded NULs, into the assertion guest.
export function observationImports(currentRows) {
  const field = (context, row, key) => currentRows()[row]?.[guestString(context, key)];
  return {
    observation_count: () => currentRows().length,
    observation_has: (context, row, key) => field(context, row, key) !== undefined,
    observation_bool(context, row, key) {
      const value = field(context, row, key);
      if (typeof value !== 'boolean') throw new Error('Missing boolean observation ' + guestString(context, key));
      return value;
    },
    observation_number(context, row, key) {
      const value = field(context, row, key);
      if (typeof value !== 'boolean' && (!Number.isInteger(value) || value < -0x80000000 || value > 0xffffffff))
        throw new Error('Invalid 32-bit observation ' + guestString(context, key));
      return Number(value);
    },
    observation_data(context, row, key, size) {
      const value = field(context, row, key);
      const bytes = typeof value === 'string' ? Buffer.from(value) : value;
      if (!(bytes instanceof Uint8Array)) throw new Error('Missing bytes for ' + guestString(context, key));
      const pointer = context.allocate(bytes.length + 1);
      if (!pointer) throw new Error('Cannot allocate observation');
      const memory = context.memory();
      memory.set(bytes, pointer);
      memory[pointer + bytes.length] = 0;
      new DataView(memory.buffer, memory.byteOffset).setUint32(size, bytes.length, true);
      return pointer;
    },
  };
}

export function caseText(directory) {
  return (context, path) => {
    const name = guestString(context, path);
    if (!/^[a-z_]+\.(tower|cases)$/.test(name)) throw new Error('Invalid case file ' + name);
    return copyText(context, readFileSync(new URL(name, directory), 'utf8'));
  };
}

export async function openObservations(imports = {}, operations = {}, stepBudget = 8192, files) {
  let rows, pending;
  const requests = {case_ready:() => pending === undefined};
  for (const [name, operation] of Object.entries(operations)) {
    requests[name] = (...args) => {
      if (pending) throw new Error('Previous case is still running');
      const result = operation(...args);
      if (result instanceof Promise) pending = result.then(batch => rows.push(...batch));
      else rows.push(...result);
    };
  }
  const host = await openTower({threads:{capacity:1}, imports:{...imports, ...requests, ...observationImports(() => rows)}});
  if (files) host.configureModules({files});
  // Synchronous guest imports may start async host work. The selected test
  // waits on case_ready before its next request or observation.
  async function runCases(entry, chunks, options) {
    rows = [];
    try {
      for (const _ of selectedTestSteps(host, entry, chunks, options, stepBudget)) {
        if (pending) { await pending; pending = undefined; }
      }
    } finally {
      try { await pending; } finally { pending = rows = undefined; }
    }
  }
  return (entry, observations, chunks = 2000, suffix = '_browser_test.tower') => {
    const options = {suffix};
    const path = '.tower/' + entry + '_test.tower';
    if (observations === undefined) return runCases(path, chunks, options);
    rows = observations;
    try { runSelectedTest(host, path, chunks, options); }
    finally { rows = undefined; }
  };
}
