// Node transport for the Tower CPU oracle. All value and effect checks live in Tower.
import {readFile} from 'node:fs/promises';
import assert from 'node:assert/strict';
import {builtins, loadTowerBytes} from '../tests/compiler-fixtures.mjs';

const [wasm, ...cases] = process.argv.slice(2);
if (!wasm) throw new Error('Usage: node playground/scripts/run-cpu-vector-oracle.mjs COMPILER.wasm [--baseline | CASE ...]');
const root = new URL('../../scaffolding/tests/cpu_vector_oracle/', import.meta.url);
const baseline = cases.length === 1 && cases[0] === '--baseline'
  ? new Map((await readFile(new URL('baseline.jsonl', root), 'utf8')).trim().split('\n')
    .map(line => JSON.parse(line)).map(row => [row.name, row]))
  : null;
const selected = baseline ? baseline.keys() : cases.length ? cases : ['control'];
const host = await loadTowerBytes(await readFile(wasm), undefined, builtins.foundation);
try {
  for (const name of selected) {
    const source = (await readFile(new URL(name + '.tower', root), 'utf8')).replaceAll('\r\n', '\n');
    const handle = host.compile(source);
    try {
      let output = '', result;
      do {
        result = host.execute(handle, 100000);
        output += result.output ?? '';
      } while (result.status === 'executing');
      const row = {name, ...result, output};
      console.log(JSON.stringify(row));
      if (baseline) assert.deepEqual(row, baseline.get(name), name);
      else if (result.status !== 'done' || result.outputTruncated || output !== '1\n') process.exitCode = 1;
    } finally {
      host.destroyExecution(handle);
    }
  }
} finally {
  host.close();
}
