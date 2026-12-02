// Verify the bound-word experiment against the shipping shader on the same GPUDevice.
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
const r=JSON.parse(await readFile(process.argv[2]));
assert.equal(r.adapter.isFallbackAdapter,false);
assert.equal(r.camera.offset,256);
assert.equal(r.camera.size,128);
assert.equal(r.camera.pipelines.length,4);
assert.ok(r.invalidBinding);
assert.equal(r.rows.length,96);
function row(name,format,filter,parity,update) {
  const match=r.rows.filter(v=>v.name===name && v.format===format && v.filter===filter && v.parity===parity && v.update===update);
  assert.equal(match.length,1);
  assert.ok(match[0].completed);
  return Buffer.from(match[0].bytes);
}
for (const format of ['rgba32float','rgba8unorm-srgb']) for (const filter of ['nearest','linear']) for (const parity of [0,1]) {
  const baseline=row('camera',format,filter,parity,0);
  for (const update of [0,1,2,3,4,5]) {
    const actual=row('camera',format,filter,parity,update);
    assert.deepEqual(actual,row('control',format,filter,parity,update));
    if (update===2 || update===4) {
      assert.notDeepEqual(actual,baseline);
      if (format==='rgba32float') assert.deepEqual([0,1,2,3].map(c=>actual.readFloatLE(16+4*c)),[0,0.25,1,1]);
    } else assert.deepEqual(actual,baseline);
    console.log(JSON.stringify({format,filter,parity,update,bytes:[...actual]}));
  }
}
