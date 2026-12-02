// Feed mapped device bytes to the compiled Tower coordinate and LUT references.
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
const env = {pow:Math.pow, log2f:Math.log2, fmaxf:Math.max, fminf:Math.min};
async function wasm(path) {
  const {instance} = await WebAssembly.instantiate(await readFile(path), {env,tower:{trap(){throw Error(path+' trapped');}}});
  instance.exports.tower_main();
  return instance.exports;
}
const cpu = await wasm('reference.wasm');
const stock = await wasm('logc.wasm'), edit = await wasm('edit.wasm');
const lut = await readFile('lut.bin');
const base = cpu.memory.grow(lut.length / 65536) * 65536;
new Uint8Array(cpu.memory.buffer,base,lut.length).set(lut);
const web = JSON.parse(await readFile(process.argv[2]));
assert.equal(web.adapter.isFallbackAdapter,false);
assert.ok(web.invalidBinding);
const history = await Promise.all(['even.bin','odd.bin'].map(path=>readFile(path)));
assert.deepEqual(await readFile('histories.raw'), Buffer.concat(history));
assert.deepEqual(web.histories,history.map(b=>[...b]));
assert.equal(web.uploads.filter(x=>x.name==='lut').length,1);
assert.equal(web.modules.present,web.modules.restored);
assert.notEqual(web.modules.present,web.modules.edit);
const filters=['nearest','linear'], formats=['rgba32float','rgba8unorm-srgb'];
function row(name, format, filter, parity) {
  const rows = web.rows.filter(r=>r.name===name && r.format===format && r.filter===filter && r.parity===parity);
  assert.equal(rows.length,1);
  assert.ok(rows[0].completed);
  return Buffer.from(rows[0].bytes);
}
for (const suffix of ['float','srgb']) {
  const size = suffix==='float'?16:4;
  const stockBytes = await readFile('stock.'+suffix);
  assert.deepEqual(await readFile('restored.'+suffix),stockBytes);
  // PR 79 computed each of the first two points with a constant coordinate.
  for (const [pixel,name] of ['grade','contrast'].entries()) {
    const control = await readFile(name+'.'+suffix);
    for (const mode of [0,1]) for (const parity of [0,1]) {
      const start = (2*mode+parity)*3*size;
      const x = (pixel-parity+3)%3;
      assert.deepEqual(stockBytes.subarray(start+x*size,start+(x+1)*size),control.subarray(start,start+size));
    }
  }
}
for (const variant of ['stock','edit']) {
  const encoded = await readFile(variant+'.srgb'), floats = await readFile(variant+'.float');
  assert.equal(encoded.length,48); assert.equal(floats.length,192);
  for (const [mode,filter] of filters.entries()) for (const parity of [0,1]) {
    const index = mode*2+parity;
    const captured=[floats.subarray(index*48,(index+1)*48),encoded.subarray(index*12,(index+1)*12)];
    for (const [i,format] of formats.entries()) {
      const expected = captured[i];
      for (const name of variant==='stock' ? ['control','present','restored'] : ['edit','editControl'])
        assert.deepEqual(row(name,format,filter,parity),expected, [name,format,filter,parity].join(' '));
    }
    for (let x=0;x<3;x++) {
      const input = [0,1,2,3].map(c=>cpu.input_channel(parity,x,c));
      const uvw = input.slice(0,3).map(v=>(variant==='stock'?stock:edit).coordinate(v,32));
      const ideal = [0,1,2,3].map(c=>cpu.cpu_sample(base,...uvw,mode,c));
      const idealBytes = ideal.map((v,c)=>cpu.ideal_byte(v,c));
      const actual = ideal.map((_,c)=>captured[0].readFloatLE((4*x+c)*4));
      const bytes = [...captured[1].subarray(x*4,x*4+4)];
      const delta = actual.map((v,c)=>v-ideal[c]);
      console.log(JSON.stringify({variant,filter,parity,x,input,uvw,actual,ideal,delta,bytes,idealBytes}));
      for (let c=0;c<4;c++)
        assert.ok(cpu.channel_matches(ideal[c],actual[c],bytes[c],c,mode,variant==='edit',input[3]));
    }
  }
}
