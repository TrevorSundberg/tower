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
