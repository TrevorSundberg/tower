import {test} from 'node:test';
import assert from 'node:assert/strict';
import {maxObjectBytes, objectsFitTransferBudget, unitSources} from '../src/compiler-object-download.mjs';

test('first-edit objects use full backing buffers and may exactly fill the transfer budget', () => {
  const large = new Uint8Array(maxObjectBytes - 2).subarray(0, 1);
  for (const producing of [false, true]) {
    assert.equal(objectsFitTransferBudget([large, new Uint8Array(1)], producing), true);
    assert.equal(objectsFitTransferBudget([large, new Uint8Array(2)], producing), true);
  }
  const over = [large, new Uint8Array(3)];
  assert.equal(objectsFitTransferBudget(over, false), false);
  assert.throws(() => objectsFitTransferBudget(over, true), {
    message: `Shipped object size exceeds package contract: objects=2, bytes=${maxObjectBytes + 1}, limit=${maxObjectBytes}, excess=1`,
  });
});

test('shipped objects belong to the files that their units read', async () => {
  const units = [{entry:'units/a.tower',object:'a.o',small:true},{entry:'units/b.tower',object:'b.o'}];
  const lists = ['tower.tower\0units/a.tower\0units/tower.tower\0','tower.tower\0units/b.tower\0b.tower\0']
    .map(names => new TextEncoder().encode(names));
  const files = {'tower.tower':'t','units/a.tower':'a','units/b.tower':'b','b.tower':'','tests/other.tower':'o'};
  const sources = (change = {}, which = units) => unitSources(which,lists,new Map(Object.entries({...files,...change})));
  const shipped = await sources();
  assert.equal(await sources({'tests/other.tower':'changed','tests/new.tower':''}),shipped);
  // A file that two units read, one that an import looked for in vain, and a unit's switch.
  assert.notEqual(await sources({'tower.tower':'T'}),shipped);
  assert.notEqual(await sources({'units/tower.tower':''}),shipped);
  assert.notEqual(await sources({},[units[0],{...units[1],small:true}]),shipped);
});
