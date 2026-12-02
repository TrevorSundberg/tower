import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';

const [wasmPath, lutPath] = process.argv.slice(2);
const [wasm, lut] = await Promise.all([readFile(wasmPath), readFile(lutPath)]);
assert.equal(lut.length, 262144);
assert.equal(createHash('sha256').update(lut).digest('hex'),
  '614c7033034d8832e88022b6f9041adaf03aa6d15a2947b85101fc5d7c6f26b3');
const {instance} = await WebAssembly.instantiate(wasm, {
  env: {pow: Math.pow}, tower: {trap() { throw Error('LUT reference trapped'); }},
});
const guest = instance.exports;
guest.tower_main();
const pointer = guest.memory.grow(lut.length / 65536) * 65536;
new Uint8Array(guest.memory.buffer, pointer, lut.length).set(lut);
const coords = [0.4268325558, 0.4963053471, 0.5373731382];
for (const [name, linear, expected] of [['trilinear', 1, [126,166,190]], ['nearest', 0, [121,158,196]]]) {
  const rgb = guest.sample_rgb(pointer, ...coords, linear);
  const bytes = [rgb >>> 16, (rgb >>> 8) & 255, rgb & 255];
  assert.deepEqual(bytes, expected);
  console.log(name, bytes.join(' '));
}
