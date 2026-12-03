import {test} from 'node:test';
import assert from 'node:assert/strict';
import {maxObjectBytes, objectsFitTransferBudget} from '../src/compiler-object-download.mjs';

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
