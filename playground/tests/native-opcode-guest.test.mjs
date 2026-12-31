import assert from 'node:assert/strict';
import {test} from 'node:test';
import {compiledDisplay} from '../src/native-opcode-guest.mjs';

test('compiled removal badges keep stream coordinates across a skipped display write', () => {
  // Only A and C fit together in the 64 KiB pane. B still occupies stdout.
  const writes = [Uint8Array.of(65),new Uint8Array(65536).fill(66),Uint8Array.of(67)];
  const offsets = [0,1,65537];
  let removed = [];
  const guest = {
    displayEffects:() => writes.flatMap((w,i) => removed.includes(i) ? [] :
      [{occurrence:i+1,stream:1,offset:offsets[i]-(i && removed.includes(0) ? 1 : 0)-
        (i === 2 && removed.includes(1) ? 65536 : 0),length:w.length}]),
    writeSlots:() => writes.length,
    writeAt:i => ({occurrence:i+1,stream:1,offset:offsets[i],size:writes[i].length,
      prefix:size => writes[i].subarray(0,size)}),
  };
  const stats = {stdoutBytes:65538,stderrBytes:0,executed:3,occurrences:3};
  const {view} = compiledDisplay(guest,{stats,dispatch:[]},undefined,1,1);
  assert.equal(view.text,'AC');
  function remove(...indices) {
    removed = indices;
    const changes = indices.map(i => ({occurrence:i+1,stream:1,otherPrefix:0,
      oldStart:offsets[i],oldLength:writes[i].length,oldPreview:writes[i].slice(0,32),
      newStart:offsets[i]-(i === 2 ? 1 : 0),newLength:0,bytes:new Uint8Array()}));
    return compiledDisplay(guest,{stats,dispatch:[],changes},view,2,1).reply.stream.stdoutRemovals;
  }
  assert.deepEqual(remove(0,2).map(r => [r.start,r.end,r.displayStart,r.displayEnd,r.preview]),
    [[0,1,0,1,'A'],[65537,65538,1,2,'C']]);
  const [hidden] = remove(1);
  assert.deepEqual([hidden.start,hidden.end,hidden.displayStart,hidden.displayEnd,hidden.preview,hidden.clipped],
    [1,65537,undefined,undefined,'B'.repeat(32),true]);
});

test('compiled removal badges coalesce adjacent Base64 writes', () => {
  const encoder = new TextEncoder();
  const prefix = new Uint8Array(568).fill(65);
  const tail = encoder.encode('ZXJpZW9ybm1vd2Vpcm5nbDthc2pudmRx');
  const removed = new Uint8Array(460);
  for (let i = 0; i < removed.length; i++) removed[i] = tail[i % tail.length];
  const writes = [prefix];
  for (let i = 0; i < 115; i++) writes.push(removed.slice(i * 4, i * 4 + 4));
  const offsets = writes.map((_, i) => i ? 568 + (i - 1) * 4 : 0);
  const guest = {
    displayEffects:count => writes.slice(0,count).map((w,i) =>
      ({occurrence:i+1,stream:1,offset:offsets[i],length:w.length})),
    writeSlots:() => writes.length,
    writeAt:i => ({occurrence:i + 1,stream:1,offset:offsets[i],size:writes[i].length,
      prefix:size => writes[i].subarray(0,size)}),
  };
  const stats = {stdoutBytes:1028,stderrBytes:0,executed:116,occurrences:116,writes:116};
  const {view} = compiledDisplay(guest,{stats,dispatch:[]},undefined,1,1);
  const changes = writes.slice(1).map((write, i) => ({occurrence:i + 2,stream:1,otherPrefix:0,
    oldStart:568 + i * 4,oldLength:write.length,newStart:568,newLength:0,bytes:new Uint8Array()}));
  const receipt = compiledDisplay(guest,{stats:{...stats,writes:1},dispatch:[],changes},view,2,1).reply.stream;
  assert.deepEqual(receipt.effects,[{occurrence:1,stream:1,offset:0,length:568}]);
  assert.equal(receipt.writes,1);
  assert.deepEqual(receipt.stdoutRemovals.map(({start,end}) => [start,end]), [[568,1028]]);
  assert.equal(receipt.stdoutRemovals[0].effects.length,115);
  assert.equal(receipt.stdoutRemovals[0].preview, new TextDecoder().decode(removed.slice(0,32)));
  assert.equal(receipt.stdoutRemovals[0].clipped,true);
});

test('compiled removals inside the output keep a seam in the new output', () => {
  // Four 4-byte writes. A splice rerun removes whole writes; later writes
  // keep their occurrences at shifted offsets and are not changed bytes.
  const encoder = new TextEncoder();
  const writes = ['AAAA','BBBB','CCCC','DDDD'].map(text => encoder.encode(text));
  let live = [0,1,2,3];
  const guest = {
    displayEffects:() => {
      let offset = 0;
      return live.map(i => ({occurrence:i+1,stream:1,offset:(offset += 4)-4,length:4}));
    },
    writeSlots:() => live.length,
    writeAt:k => ({occurrence:live[k]+1,stream:1,offset:k*4,size:4,prefix:size => writes[live[k]].subarray(0,size)}),
  };
  const stats = {stdoutBytes:16,stderrBytes:0,executed:4,occurrences:4,writes:4};
  const {view} = compiledDisplay(guest,{stats,dispatch:[]},undefined,1,1);
  function remove(...indices) {
    live = [0,1,2,3].filter(i => !indices.includes(i));
    let gone = 0;
    const changes = indices.map(i => ({occurrence:i+1,stream:1,otherPrefix:0,oldStart:i*4,oldLength:4,
      newStart:(i-gone++)*4,newLength:0,bytes:new Uint8Array()}));
    return compiledDisplay(guest,{stats:{...stats,writes:live.length},dispatch:[],changes},view,2,1).reply;
  }
  const middle = remove(1,2);
  assert.equal(middle.result.output,'AAAADDDD');
  assert.deepEqual(middle.stream.outputChanges,[]);
  assert.deepEqual(middle.stream.stdoutRemovals.map(r => [r.start,r.end,r.displayStart,r.displayEnd,r.outputPosition,r.preview,r.effects.length]),
    [[4,12,4,12,4,'BBBBCCCC',2]]);
  const apart = remove(1,3);
  assert.equal(apart.result.output,'AAAACCCC');
  assert.deepEqual(apart.stream.stdoutRemovals.map(r => [r.start,r.end,r.outputPosition,r.preview]),
    [[4,8,4,'BBBB'],[12,16,8,'DDDD']]);
});

test('compiled trap belongs to one revision even when its writes are reused', () => {
  const writes = [{occurrence:1,stream:2,offset:0,length:1}];
  const guest = {
    displayEffects:() => writes,
    writeSlots:() => 1,
    writeAt:() => ({...writes[0],size:1,prefix:() => Uint8Array.of(65)}),
  };
  const stats = {stdoutBytes:0,stderrBytes:1,executed:1,occurrences:2,writes:1};
  const receipt = {stats,dispatch:[]};
  const first = compiledDisplay(guest,receipt,undefined,1,1);
  const trap = {message:'Expected a decimal digit',offset:17};
  const stopped = compiledDisplay(guest,{...receipt,trap},first.view,2,1);
  assert.equal(stopped.reply.result.status,'error');
  assert.equal(stopped.reply.result.error,trap.message);
  assert.equal(stopped.reply.result.output,'A');
  assert.equal(stopped.reply.opcodeReceipt.writeBase,1);
  assert.deepEqual(stopped.reply.opcodeReceipt.trap,trap);
  const fixed = compiledDisplay(guest,receipt,stopped.view,3,1).reply;
  assert.equal(fixed.opcodeReceipt.writeBase,2);
  assert.equal(fixed.opcodeReceipt.trap,undefined);
  assert.equal(fixed.result.status,'done');
  assert.equal(fixed.result.error,'');
});
