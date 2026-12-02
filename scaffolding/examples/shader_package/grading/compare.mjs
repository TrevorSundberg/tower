import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';

// Transport the Vulkan and browser mappings into the same CPU-oracle comparison.
const web = JSON.parse(await readFile(process.argv[2], 'utf8'));
const reference = JSON.parse(await readFile('reference.json','utf8'));
assert.equal(web.adapter.isFallbackAdapter,false);
assert.equal(web.rows.length, reference.length * 2);
const {instance} = await WebAssembly.instantiate(await readFile('reference.wasm'), {
  env:{pow:Math.pow},tower:{trap(){throw Error('reference trapped');}}
});
for (const {name, filter, raw, rgba} of reference) {
  const product = name === 'edited' ? 'edited' : 'grade';
  const lut = name === 'alpha' ? 'alpha' : 'lut';
  const sha = async path => createHash('sha256').update(await readFile(path)).digest('hex');
  for (const [format, suffix] of [['rgba32float','float'],['rgba8unorm-srgb','srgb']]) {
    const row = web.rows.find(r => r.name === name && r.filter === filter && r.format === format);
    assert.ok(row?.completed);
    assert.deepEqual([row.group,row.imageSlot,row.samplerSlot], name === 'edited' ? [0,17,3] : [0,298,806]);
    assert.equal(row.lutSha, await sha(lut+'.bin'));
    assert.equal(row.vertex, await sha('vertex.wgsl'));
    assert.equal(row.fragment, await sha(product+'.wgsl'));
    const bytes = await readFile('captures/'+[name,filter,suffix].join('-')+'.bin');
    assert.deepEqual([...bytes], row.bytes);
    const actual = suffix === 'srgb' ? [...bytes] : raw.map((_,i)=>bytes.readFloatLE(i*4));
    console.log(JSON.stringify({name,filter,format,actual,reference:suffix==='srgb'?rgba:raw}));
    if (suffix === 'srgb') assert.deepEqual(actual, rgba);
    else if (filter === 'nearest') assert.deepEqual(actual,raw);
    else {
      // Exact ideal trilinear values and differences remain in the report.
      // Check each raw channel is finite and converts to the independently expected byte.
      actual.forEach((v,c) => {
        assert.ok(Number.isFinite(v));
        assert.equal(instance.exports.attachment_code(v,c),rgba[c]);
      });
    }
  }
}
