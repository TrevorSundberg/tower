// Run in the camera site directory with the completed browser capture.
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';

async function wasm(name) {
  const env = {pow:Math.pow, log2f:Math.log2, fminf:Math.min, fmaxf:Math.max};
  const {instance} = await WebAssembly.instantiate(await readFile(name+'.wasm'),
    {env,tower:{trap(){throw Error(name+' trapped');}}});
  instance.exports.tower_main();
  return instance.exports;
}
const cases = await wasm('camera_cases');
const cpu = await wasm('camera_reference');
const web = JSON.parse(await readFile(process.argv[2]));
const steps = cases.camera_steps();
assert.equal(web.adapter.isFallbackAdapter,false);
assert.equal(web.camera.offset,256);
assert.equal(web.camera.size,128);
assert.equal(web.camera.pipelines.length,10);
assert.equal(web.rows.length,10*2*2*steps);
assert.ok(web.invalidBinding);
assert.equal(web.modules.camera,web.modules.restored_mask);
assert.notEqual(web.modules.camera,web.modules.edited_mask);
const lut = await readFile('lut.bin');
const histories = await Promise.all(['even.bin','odd.bin'].map(file=>readFile(file)));
assert.deepEqual(web.histories,histories.map(data=>[...data]));
assert.deepEqual(await readFile('histories.raw'),Buffer.concat(histories));
const base = cpu.memory.grow(Math.ceil((lut.length+48)/65536))*65536;
new Uint8Array(cpu.memory.buffer,base,lut.length).set(lut);
const texels = base+lut.length;
new Uint8Array(cpu.memory.buffer,texels,48).set(Buffer.concat(histories));

const ptr = cases.memory.grow(1)*65536;
for (let update=0;update<steps;update++) {
  cases.camera_update(ptr,update);
  const words = new DataView(cases.memory.buffer,ptr,512);
  const receipts = web.camera.words.filter(r=>r.update===update);
  assert.equal(receipts.length,20);
  for (const r of receipts) {
    assert.equal(r.flags,cases.expected_flags(update)>>>0);
    assert.equal(r.decoy,words.getUint32(124,true));
    assert.equal(r.neighbor,words.getUint32(376,true));
  }
}
assert.deepEqual(web.uniform,[...new Uint8Array(cases.memory.buffer,ptr,512)]);
const variants = ['camera','complement','edited_mask','restored_mask'];
for (const [suffix,format] of [['float','rgba32float'],['srgb','rgba8unorm-srgb']]) {
  const size = suffix==='float' ? 48 : 12;
  const files = Object.fromEntries(await Promise.all([...variants,'threshold'].map(async name=>{
    const data=await readFile(name+'.'+suffix);
    assert.equal(data.length,steps*4*size);
    return [name,data];
  })));
  for (const [mode,filter] of ['nearest','linear'].entries()) for (const parity of [0,1]) {
    function native(name,step) {
      const at=((step*2+mode)*2+parity)*size;
      return files[name].subarray(at,at+size);
    }
    function browser(name,step) {
      const rows=web.rows.filter(r=>r.name===name && r.format===format && r.filter===filter && r.parity===parity && r.update===step);
      assert.equal(rows.length,1);
      assert.ok(rows[0].completed);
      return Buffer.from(rows[0].bytes);
    }
    // The retained PR 119 binary grades zero and clamps 0x90000000.
    const rawStep=Array.from({length:steps},(_,step)=>step).find(step=>(cases.expected_flags(step)>>>0)===0x90000000);
    assert.ok(rawStep!==undefined);
    const grade=native('threshold',0), raw=native('threshold',rawStep);
    assert.notDeepEqual(grade,raw);
    for (let step=0;step<steps;step++) {
      const flags=cases.expected_flags(step)>>>0;
      assert.deepEqual(native('threshold',step), flags>=0x80040000 ? raw : grade);
      const control=browser('control',step);
      assert.deepEqual(control,cases.expected_raw(step) ? raw : grade);
      for (const name of variants) {
        const takeRaw=name==='complement' ? !cases.expected_raw(step) :
          name==='edited_mask' ? cases.expected_low(step) : cases.expected_raw(step);
        const expected=takeRaw ? raw : grade;
        assert.deepEqual(native(name,step),expected);
        assert.deepEqual(browser(name,step),expected);
      }
    }
    for (const [takeRaw,data] of [[false,grade],[true,raw]]) {
      for (let x=0;x<3;x++) for (let c=0;c<4;c++) {
        const ideal=cpu.expected_channel(base,texels+(parity*3+x)*8,takeRaw,mode,c);
        const index=x*4+c;
        const actual=suffix==='float' ? data.readFloatLE(index*4) : data[index];
        const wanted=suffix==='float' ? ideal : cpu.attachment_code(ideal,c);
        const tolerance=c===3 ? 0 : suffix==='srgb' ? Number(!takeRaw) : (mode && !takeRaw ? 1/2048 : 0);
        assert.ok(Math.abs(actual-wanted)<=tolerance,JSON.stringify({filter,parity,x,c,takeRaw,actual,wanted}));
        console.log(JSON.stringify({format,filter,parity,x,c,takeRaw,actual,wanted}));
      }
    }
  }
}
