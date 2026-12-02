// Feed hardware mappings to the checked Tower frame and independent LUT sampler.
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
const env={log2f:Math.log2,fminf:Math.min,fmaxf:Math.max,pow:Math.pow};
async function reference(file) {
  const {instance} = await WebAssembly.instantiate(await readFile(file),{env,tower:{trap(){throw Error(file+' trapped');}}});
  instance.exports.tower_main();
  return instance.exports;
}
const cpu=await reference('reference.wasm'), frame=await reference('frame_reference.wasm');
const lut=await readFile('lut.bin'), p=cpu.memory.grow(lut.length/65536)*65536;
new Uint8Array(cpu.memory.buffer,p,lut.length).set(lut);
const web=JSON.parse(await readFile(process.argv[2]));
assert.equal(web.adapter.isFallbackAdapter,false);
assert.ok(web.invalidBinding);
const histories=await Promise.all(['even.bin','odd.bin'].map(path=>readFile(path)));
assert.deepEqual(web.histories,histories.map(b=>[...b]));
assert.deepEqual(await readFile('histories.raw'),Buffer.concat(histories));
const mappings=new Map();
for (const row of web.rows) {
  const key=[row.name,row.update,row.filter,row.parity,row.format].join('/');
  assert.ok(row.completed && !mappings.has(key));
  mappings.set(key,Buffer.from(row.bytes));
}
assert.equal(mappings.size,64);
const filters=['nearest','linear'];
for (const name of ['frame','swapped']) {
  const encoded=await readFile(name+'.srgb'), floats=await readFile(name+'.float');
  assert.equal(encoded.length,96); assert.equal(floats.length,384);
  const control=name==='frame'?'constant_rgb':'constant_bgr';
  assert.deepEqual(encoded.subarray(encoded.length/2),await readFile(control+'.srgb'));
  assert.deepEqual(floats.subarray(floats.length/2),await readFile(control+'.float'));
  for (const update of [0,1]) for (const [mode,filter] of filters.entries()) for (const parity of [0,1]) {
    const input=frame.reference_frame(update);
    if (name==='swapped') frame.swap_reference_bias(input);
    const index=(update*2+mode)*2+parity;
    const rgba=encoded.subarray(index*12,(index+1)*12), linear=floats.subarray(index*48,(index+1)*48);
    for (const [format,expected] of [['rgba32float',linear],['rgba8unorm-srgb',rgba]]) {
      const suffix=[update,filter,parity,format].join('/');
      assert.deepEqual(mappings.get(name+'/'+suffix),expected);
      assert.deepEqual(mappings.get((name==='frame'?'probeControl':'probeControlSwapped')+'/'+suffix),expected);
      const old=await readFile(format==='rgba32float'?'stock.float':'stock.srgb');
      if (!update) assert.deepEqual(expected,old.subarray(index*expected.length,(index+1)*expected.length));
      if (update && name==='swapped') assert.notDeepEqual(expected,mappings.get('frame/'+suffix));
    }
    for (let x=0;x<3;x++) {
      const uvw=[0,1,2].map(c=>frame.frame_coordinate(input,c,cpu.input_channel(parity,x,c),32));
      const ideal=[0,1,2,3].map(c=>cpu.cpu_sample(p,...uvw,mode,c));
      const actual=ideal.map((v,c)=>linear.readFloatLE((4*x+c)*4));
      const stored=[...rgba.subarray(x*4,x*4+4)], codes=ideal.map((v,c)=>cpu.ideal_byte(v,c));
      console.log(JSON.stringify({name,update,filter,parity,x,uvw,actual,ideal,stored,codes}));
      assert.equal(actual[3],1); assert.equal(stored[3],255);
      for (let c=0;c<3;c++) {
        assert.ok(Math.abs(actual[c]-ideal[c]) <= (mode?(update?1/1024:1/2048):0));
        // PR 100's nearest red attachment at the depth-8156 scene texel.
        const rounding=!update && !mode && c===0 && cpu.input_channel(parity,x,3)===8156 ? -1 : 0;
        assert.equal(stored[c],codes[c]+rounding);
      }
    }
  }
}
if (process.argv[3]) {
  const borrowed=JSON.parse(await readFile(process.argv[3]));
  assert.equal(borrowed.adapter.isFallbackAdapter,false);
  assert.deepEqual(borrowed.errors,[]);
  assert.equal(borrowed.frames.length,32);
  for (const row of borrowed.frames) {
    const expected=mappings.get(['frame',+row.biased,row.linear?'linear':'nearest',0,'rgba8unorm-srgb'].join('/'));
    const pixel=[...expected.subarray(row.parity*4,(row.parity+1)*4)];
    assert.equal(row.rgba.length,row.width*row.height*4);
    for (let i=0;i<row.rgba.length;i+=4) assert.deepEqual(row.rgba.slice(i,i+4),pixel);
  }
  for (const size of [2,5]) {
    const frames=borrowed.frames.filter(r=>r.variant==='memory' && r.width===size);
    assert.equal(frames.length,8);
    assert.equal(new Set(frames.map(r=>r.pipelines[1])).size,1);
  }
}
