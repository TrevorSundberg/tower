import assert from 'node:assert/strict';
import {test} from 'node:test';
import {compiledDisplay} from '../src/native-opcode-guest.mjs';

test('compiled removal badges keep stream coordinates across a skipped display write', () => {
  // Only A and C fit together in the 64 KiB pane. B still occupies stdout.
  const writes = [Uint8Array.of(65),new Uint8Array(65536).fill(66),Uint8Array.of(67)];
  const offsets = [0,1,65537];
  const guest = {
    writeSlots:() => writes.length,
    writeAt:i => ({occurrence:i+1,stream:1,offset:offsets[i],size:writes[i].length,
      prefix:size => writes[i].subarray(0,size)}),
  };
  const stats = {stdoutBytes:65538,stderrBytes:0,executed:3,occurrences:3};
  const {view} = compiledDisplay(guest,{stats,dispatch:[]},undefined,1,1);
  assert.equal(view.text,'AC');
  function remove(...indices) {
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
