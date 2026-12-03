// Host boundary for mapped attachments and the independent Tower/Wasm oracle.
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';

async function wasm(name) {
  const {instance} = await WebAssembly.instantiate(await readFile(name+'.wasm'), {
    env:{pow:Math.pow,log2f:Math.log2,fminf:Math.min,fmaxf:Math.max},
    tower:{trap(){throw Error(name+' trapped');}}
  });
  instance.exports.tower_main();
  return instance.exports;
}

const helpers = process.argv[3] === 'output-helpers';
const cpu = await wasm(helpers ? 'output_reference' : 'hud_reference'), cases = await wasm('hud_cases');
const report = JSON.parse(await readFile(process.argv[2]));
assert.equal(report.adapter.isFallbackAdapter,false);
const histories = await Promise.all(['even.bin','odd.bin'].map(p=>readFile(p)));
assert.deepEqual(report.histories,histories.map(b=>[...b]));
assert.deepEqual(await readFile('histories.raw'),Buffer.concat(histories));
const lut = await readFile('lut.bin');
const data = Buffer.concat([lut,...histories]);
const base = cpu.memory.grow(Math.ceil(data.length/65536))*65536;
new Uint8Array(cpu.memory.buffer,base,data.length).set(data);
const steps = cases.hud_steps();
const names = ['camera','hud','edited','restored','wrapped'];
const edits = new Set();
const keys = new Set();
for (const name of names) {
  for (const [suffix,format] of [['float','rgba32float'],['srgb','rgba8unorm-srgb']]) {
    const native = await readFile(name+'.'+suffix);
    const stock = await readFile('hud.'+suffix);
    const stride = 12*(suffix==='float'?4:1);
    assert.equal(native.length,steps*4*stride);
    if (name==='restored' || name==='wrapped') {
      const equivalent = helpers && name==='wrapped' ? await readFile('edited.'+suffix) : stock;
      assert.deepEqual(native,equivalent);
    }
    for (const row of report.rows.filter(r=>r.name===name && r.format===format)) {
      const {filter,parity,update}=row;
      assert.ok(row.completed && ['nearest','linear'].includes(filter) && [0,1].includes(parity) && update>=0 && update<steps);
      const key=[name,format,filter,parity,update].join(',');
      assert.ok(!keys.has(key)); keys.add(key);
      const linear=filter==='linear', flags=cases.hud_flags(update)>>>0;
      const at=((update*2+Number(linear))*2+parity)*stride;
      const frame=native.subarray(at,at+stride);
      assert.deepEqual(Buffer.from(row.bytes),frame,key);
      for (let x=0;x<3;x++) for (let c=0;c<4;c++) {
        const inputs=[base,base+lut.length+(parity*3+x)*8,flags,linear,x,c];
        const ideal=helpers && name!=='camera'
          ? cpu.output_channel(...inputs,name==='edited' || name==='wrapped')
          : cpu.hud_channel(...inputs,helpers || name!=='camera',name==='edited');
        const index=x*4+c;
        const wanted=suffix==='float'?ideal:cpu.attachment_code(ideal,c);
        const actual=suffix==='float'?frame.readFloatLE(index*4):frame[index];
        const tolerance=c===3 || (flags&0x10040000)!==0 ? 0 : suffix==='srgb'?1: linear?1/2048:0;
        assert.ok(Math.abs(actual-wanted)<=tolerance,JSON.stringify({key,x,c,flags,actual,wanted}));
        const original=suffix==='float'?stock.readFloatLE(at+index*4):stock[at+index];
        if (name==='edited' && actual!==original) edits.add(update+','+x);
      }
    }
  }
}
assert.equal(keys.size,names.length*8*steps);
const expectedEdits=new Set();
for (let step=0;step<steps;step++) {
  const flags=cases.hud_flags(step)>>>0;
  if (helpers) {
    if ((flags&0x10040000)===0) for (const x of [0,2]) expectedEdits.add(step+','+x);
  } else if ((flags&0x10050000)===0 && (flags&65535)%10===9) expectedEdits.add(step+',2');
}
assert.ok(expectedEdits.size); assert.deepEqual(edits,expectedEdits);
console.log(JSON.stringify({readbacksPerApi:keys.size,rgbaPixelsPerApi:keys.size*3,editedStepAndPixel:[...edits],adapter:report.adapter}));
