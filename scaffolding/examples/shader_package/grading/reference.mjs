import {readFile, writeFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';

const lut = await readFile('lut.bin');
assert.equal(createHash('sha256').update(lut).digest('hex'),
  '614c7033034d8832e88022b6f9041adaf03aa6d15a2947b85101fc5d7c6f26b3');
const {instance} = await WebAssembly.instantiate(await readFile('reference.wasm'), {
  env: {pow: Math.pow}, tower: {trap() { throw Error('reference trapped'); }}
});
const ref = instance.exports;
ref.tower_main();
const pointer = ref.memory.grow(lut.length / 65536) * 65536;
const texels = new Uint8Array(ref.memory.buffer, pointer, lut.length);
texels.set(lut);
const rows = [];
for (const name of ['grade', 'edited', 'alpha']) {
  const edit = name === 'edited';
  const position = (edit ? [0.4268325558, 0.4963053471, 0.5373731382]
    : [0.45973777770996094, 0.46869713068008423, 0.4922831356525421]).map(Math.fround);
  if (name === 'alpha') {
    ref.edit_alpha(pointer);
    await writeFile('alpha.bin', texels);
  }
  for (const filter of ['linear','nearest']) {
    const linear = filter === 'linear';
    const raw = [0,1,2,3].map(c => ref.sample_channel(pointer, ...position, linear, c));
    const rgba = raw.map((v,c) => ref.attachment_code(v,c));
    assert.deepEqual(rgba.slice(0,3), edit ? (linear ? [126,166,190] : [121,158,196])
      : (linear ? [141,147,162] : [135,135,156]));
    rows.push({name, filter, position, raw, rgba});
  }
}
await writeFile('reference.json', JSON.stringify(rows,null,2)+'\n');
