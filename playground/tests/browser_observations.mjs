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

export async function openObservations(imports = {}) {
  let rows;
  const host = await openTower({threads:{capacity:1}, imports:{...imports, ...observationImports(() => rows)}});
  return (entry, observations) => {
    rows = observations;
    try { runSelectedTest(host, '.tower/' + entry + '_test.tower', 2000, {suffix:'_browser_test.tower'}); }
    finally { rows = undefined; }
  };
}
