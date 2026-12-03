import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {test} from 'node:test';
import {builtins, loadTowerBytes} from './compiler-fixtures.mjs';

const wasm = await readFile(process.env.TOWER_TEST_WASM || new URL('../../build/browser-wasi/tower.wasm', import.meta.url));
const source = await readFile(new URL('../../scaffolding/tests/whole_program_bulk_expression_fixture.tower', import.meta.url),'utf8');

for (const pointerBytes of [4,8]) {
  test(`prepared Graph opcode pages retain display ownership at guest width ${pointerBytes}`, async () => {
    const host = await loadTowerBytes(wasm,undefined,builtins.foundation);
    const handle = host.compile(source,{pointerBytes});
    try {
      const session = host.openGraphInput(handle,17,{opcodes:true});
      const page = (inputId,table,count = 1) => session.inspectCandidate({sourceRevision:17,inputId,table,first:0,count});
      const run = (id,stdin,displayed) => {
        session.begin(stdin,id,displayed);
        assert.throws(() => session.step(id+1,17), /matching running/);
        let result;
        while (!result) result = session.step(id,17);
        return result;
      };
      const initial = run(1,'(2+3)*(7-4)');
      assert.equal(initial.result.output,'15\n');
      assert.equal(page(1,'rows').items[0].id,1);
      assert.deepEqual(page(1,'dispatches').items,[]);
      const edited = run(2,'(2+8)*(7-4)',1);
      const candidates = page(2,'dispatches',512);
      assert.equal(candidates.items.length,edited.opcodeReceipt.reexecuted);
      assert.ok(candidates.items.length > 0);
      assert.ok(edited.trace.rows.length > 0);
      assert.throws(() => page(1,'dispatches'), /matching prepared/);
      assert.throws(() => page(2,'rows',129), /Invalid opcode page/);
      assert.throws(() => session.begin('x',3,99), /displayed revision/);
      assert.deepEqual(page(2,'dispatches',512),candidates);
      // Ticket 2 was inspected but never displayed. Ticket 3 repeats ticket 1.
      const repeated = run(3,'(2+3)*(7-4)',1);
      assert.equal(repeated.opcodeReceipt.reexecuted,0);
      assert.deepEqual(repeated.trace.rows,[]);
      assert.throws(() => page(2,'rows'), /matching prepared/);
      assert.throws(() => run(4,'(2+3)/(7-4)',3), error =>
        error.graphInputRejected?.acceptedRevision === 3 && error.message.length > 0);
      assert.throws(() => page(4,'rows'), /matching prepared/);
      assert.deepEqual(session.inspect({sourceRevision:17,displayedStreamId:3,table:'dispatches',first:0,count:1}).items,[]);
    } finally { host.destroyExecution(handle); host.close(); }
  });
}
