import {test} from 'node:test';
import assert from 'node:assert/strict';
import {limitReceipts, maxObjectBytes, objectsFitTransferBudget} from '../src/compiler-object-download.mjs';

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

test('retained texts that fill the budget never cost a later unit its list of files', () => {
  const unit = (reads, raw) => ({reads:new Uint8Array(reads), readSize:reads, lookupVersion:1, raw:raw && new Uint8Array(raw)});
  const sizes = receipts => receipts.map(receipt => receipt && [receipt.reads.byteLength, receipt.raw?.byteLength]);
  // After the first two units, 4 bytes would be left for the 8 of the last list.
  const full = [unit(4,60), unit(4,28), undefined, unit(8,10)], last = full[3];
  limitReceipts(full, 100);
  assert.deepEqual(sizes(full), [[4,60], [4,undefined], undefined, [8,10]]);
  assert.equal(full[1].lookupVersion, 1);
  assert.equal(full[1].readSize, 4);
  assert.equal(full[3], last);
  const exact = [unit(4,60), unit(4,28), unit(4)];
  limitReceipts(exact, 100);
  assert.deepEqual(sizes(exact), [[4,60], [4,28], [4,undefined]]);
  const textless = [unit(4,60), unit(4,1)];
  limitReceipts(textless, 8);
  assert.deepEqual(sizes(textless), [[4,undefined], [4,undefined]]);
});
