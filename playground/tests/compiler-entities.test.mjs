import {test} from 'node:test';
import assert from 'node:assert/strict';
import {openTower, runSelectedTest} from './compiler_test_host.mjs';

const store = (await openTower()).exports;
const storeCalls = Object.fromEntries([
  'entity_store_create', 'entity_store_dispose', 'entity_store_count', 'entity_store_component_count',
  'entity_create', 'entity_release', 'entity_register', 'entity_query_at',
  'entity_component_add', 'entity_component_remove', 'entity_component_get',
  'entity_component_data', 'entity_component_from_data',
].map(name => [name, {wasm:store[name]}]));

// The probe's own pointers and the compiler store's payload pointers refer to
// different Wasm memories. Only the two payload operations access compiler memory.
const exportedQueryCounts = [];
const probes = await openTower({threads:{capacity:1}, imports:{
  ...storeCalls,
  entity_query_count(_context, type) {
    const count = store.entity_query_count(type);
    exportedQueryCounts.push(count);
    return count;
  },
  entity_payload_write(_context, data, value) { new DataView(store.memory.buffer).setUint32(data, value, true); },
  entity_payload_read(_context, data) { return new DataView(store.memory.buffer).getUint32(data, true); },
}});

test('the browser compiler exposes its real Tower entity store and component query index', () => {
 // Use the ABI declarations alone. Default companion discovery also loads
 // the native owner, whose definitions would shadow the compiler exports.
 exportedQueryCounts.length = 0;
 runSelectedTest(probes, '.tower/tests/entity_store_test.tower', 5000, {suffix:'_browser_test.tower'});
 assert.deepEqual(exportedQueryCounts, [300, 150]);
});
