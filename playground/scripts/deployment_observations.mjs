// Local assertion VM. The site under test only supplies HTTP and browser data.
import {existsSync, readdirSync, readFileSync} from 'node:fs';
import {inspect} from 'node:util';
import {loadTower} from '../src/tower-host.mjs';
import {moduleText} from '../tests/module_case_host.mjs';
import {observationImports} from '../tests/node_observations.mjs';
import {guestString} from '../tests/guest_text.mjs';
import {runSelectedTest} from '../tests/selected_test.mjs';

const read = path => readFileSync(new URL(path, import.meta.url), 'utf8');
export async function openDeploymentChecks() {
  let receipt, row;
  const field = (ctx, key) => receipt[guestString(ctx, key)];
  const imports = {
    ...observationImports(() => row),
    select_row(ctx, key, index) { row = field(ctx, key)[index]; },
    array_length(ctx, key) {
      const value = field(ctx, key);
      if (!Array.isArray(value)) throw new TypeError('Expected array at '+guestString(ctx, key));
      return value.length;
    },
    field_count(ctx, key) {
      const name = guestString(ctx, key);
      return Object.keys(name ? receipt[name] : row).length;
    },
    item_text:(ctx, key, index) => moduleText(ctx, field(ctx, key)[index]),
    item_width:(_ctx, index) => receipt.widths[index],
    header_byte:(_ctx, offset) => receipt.bytes[offset],
  };
  const builtins = Object.fromEntries(['bedrock','foundation_syntax','types','foundation','tower',
    'library/testing','backend/text','library/vector'].map(name => [name, read('../../scaffolding/'+name+'.tower')]));
  const installed = new URL('../../build/browser-wasi/tower.wasm', import.meta.url);
  const image = process.env.TOWER_TEST_WASM ?? (existsSync(installed) ? installed : new URL('../dist/tower.wasm', import.meta.url));
  const entry = 'playground/scripts/verify_deployment.tower';
  const source = path => ({path, text:read('../../'+path)});
  const support = [entry, 'playground/tests/node_cases/observations.tower', 'playground/tests/node_cases/text_patterns.tower'].map(source);
  const companions = new Map(readdirSync(new URL('.', import.meta.url))
    .filter(file => file.startsWith('verify_deployment_') && file.endsWith('_test.tower'))
    .map(file => [file, source('playground/scripts/'+file)]));
  const vm = await loadTower(readFileSync(image), undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower:builtins.tower, imports, builtins, threads:{capacity:1}});
  return {
    run(group, data) {
      const suffix = '_'+group+'_test.tower';
      const test = companions.get('verify_deployment'+suffix);
      if (!test) throw new Error('Missing deployment companion for '+group);
      receipt = row = data;
      try {
        runSelectedTest(vm, entry, 2048, {suffix, files:[...support, test]});
      } catch (cause) {
        const subject = row?.name ?? row?.label ?? data.example ?? data.phase ?? group;
        const detail = inspect(row, {depth:1, maxStringLength:160, maxArrayLength:12});
        throw new Error(subject+': '+cause.message+'\nObserved '+detail, {cause});
      } finally { receipt = row = undefined; }
    },
    close:() => vm.close(),
  };
}
