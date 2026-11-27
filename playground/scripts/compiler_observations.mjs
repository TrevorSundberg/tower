// One assertion reactor per command. The measured compilers keep their own
// images, module sets and warm state. Rows contain observations from real calls.
import {existsSync, readFileSync} from 'node:fs';
import {loadTower} from '../src/tower-host.mjs';
import {observationImports} from '../tests/node_observations.mjs';
import {copyText, guestString} from '../tests/guest_text.mjs';
import {runSelectedTest} from '../tests/selected_test.mjs';

const encode = new TextEncoder();

export async function openCompilerChecks() {
  const source = path => ({path, text:readFileSync(new URL('../../'+path, import.meta.url), 'utf8')});
  const builtins = Object.fromEntries(['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower',
    'library/testing', 'backend/text', 'library/vector', 'library/test_data']
    .map(name => [name, source('scaffolding/'+name+'.tower').text]));
  const support = ['playground/scripts/compiler_observations.tower',
    'playground/tests/node_cases/observations.tower'].map(source);
  let rows, row, edited;
  const installed = new URL('../../build/browser-wasi/tower.wasm', import.meta.url);
  const image = process.env.TOWER_ASSERT_WASM ?? process.env.TOWER_TEST_WASM ??
    (existsSync(installed) ? installed : new URL('../dist/tower.wasm', import.meta.url));
  const imports = {
    ...observationImports(() => row),
    sample_count:() => rows.length,
    select_sample:(_, index) => { row = rows[index]; },
    hash_count:(ctx, key) => Object.keys(row[guestString(ctx, key)]).length,
    reactor_name:(ctx, index) => copyText(ctx, Object.keys(row.previous)[index]),
    reactor_digest:(ctx, group, name) => copyText(ctx, row[guestString(ctx, group)][guestString(ctx, name)]),
    save_edited_source:(ctx, ptr) => { edited = guestString(ctx, ptr); },
    sample_bytes(ctx, key, size) {
      const field = guestString(ctx, key);
      const value = row[field];
      if (field === 'output' && typeof value !== 'string') throw new TypeError('Expected guest output text');
      if (field === 'object' && !(value instanceof Uint8Array)) throw new TypeError('Expected object bytes');
      const bytes = typeof value === 'string' ? encode.encode(value) : value;
      const address = ctx.allocate(bytes.length || 1);
      if (!address) throw new Error('Unable to copy sample bytes');
      const memory = ctx.memory();
      memory.set(bytes, address);
      new DataView(memory.buffer, memory.byteOffset).setUint32(size, bytes.length, true);
      return address;
    },
  };
  const vm = await loadTower(readFileSync(image), undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower:builtins.tower, builtins, threads:{capacity:1}, imports});
  return {
    run(name, observations) {
      const entry = source('playground/scripts/'+name+'_test.tower');
      rows = observations;
      row = rows[0];
      try {
        runSelectedTest(vm, entry.path, 25000, {files:[entry, ...support], suffix:'_selected_test.tower'});
        return edited;
      } catch (cause) {
        throw new Error([name, row?.label, row?.error, cause.message].filter(Boolean).join('\n'), {cause});
      } finally { rows = row = edited = undefined; }
    },
    close:() => vm.close(),
  };
}
