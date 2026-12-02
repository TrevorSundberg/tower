// Feed the Tower CPU Wasm its host pow import and compare the mapped device files.
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {join} from 'node:path';

const [wasm, captures, browser] = process.argv.slice(2);
if (!wasm || !captures) throw Error('usage: check_native.mjs reference.wasm capture-directory [browser-receipt-directory]');
const {instance} = await WebAssembly.instantiate(await readFile(wasm), {
  env: {pow: Math.pow}, tower: {trap() { throw Error('Tower pixel reference trapped'); }},
});
instance.exports.tower_main();
for (const format of ['rgba8unorm', 'rgba8unorm-srgb', 'bgra8unorm-srgb']) {
  const oracle = opaque => {
    const bytes = Buffer.alloc(16);
    for (let pixel = 0; pixel < 4; ++pixel) {
      const value = instance.exports.reference_pixel(pixel % 2, format.endsWith('-srgb'),
        format.startsWith('bgra') && !opaque, opaque);
      bytes.writeUInt32LE(value >>> 0, pixel * 4);
    }
    return bytes;
  };
  const actual = await readFile(join(captures, format + '.bin'));
  console.log(format, 'stored', actual.toString('hex'), 'CPU', oracle(false).toString('hex'));
  assert.deepEqual(actual, oracle(false), format);
  if (browser) {
    const trace = JSON.parse(await readFile(join(browser, format + '.json'), 'utf8'));
    assert.equal(trace.readbacks.length, 2);
    for (const mapped of trace.readbacks) assert.deepEqual(actual, Buffer.from(mapped), format);
    for (const shot of [trace.firstVisible, trace.visible]) assert.deepEqual(Buffer.from(shot), oracle(true), format);
  }
}
