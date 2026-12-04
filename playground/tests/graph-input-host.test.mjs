import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {test} from 'node:test';
import {builtins, loadTowerBytes} from './compiler-fixtures.mjs';

const wasm = await readFile(process.env.TOWER_TEST_WASM || new URL('../../build/browser-wasi/tower.wasm', import.meta.url));
const source = await readFile(new URL('../../scaffolding/tests/whole_program_bulk_expression_fixture.tower', import.meta.url),'utf8');
const copyWrite = await readFile(new URL('../../scaffolding/tests/whole_program_copy_write_order_fixture.tower', import.meta.url),'utf8');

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

  test(`Graph pages order an inserted copy and write at guest width ${pointerBytes}`, async () => {
    const host = await loadTowerBytes(wasm,undefined,builtins.foundation);
    const handle = host.compile(copyWrite,{pointerBytes});
    try {
      const sourceRevision = 17;
      const session = host.openGraphInput(handle,sourceRevision,{opcodes:true});
      const edit = (id,stdin,displayed) => {
        session.begin(stdin,id,displayed);
        let reply;
        while (!reply) reply = session.step(id,31);
        return reply;
      };
      function pages(table, ticket, candidate) {
        const count = table === 'rows' ? 128 : 512, items = [];
        for (let first=0;;first+=count) {
          const args = {sourceRevision,table,first,count};
          const page = candidate ? session.inspectCandidate({...args,inputId:ticket})
            : session.inspect({...args,displayedStreamId:ticket});
          items.push(...page.items);
          if (page.items.length < count) return items;
        }
      }
      const cold = edit(1,'0abcdefgh');
      assert.equal(cold.result.output,'cdh');
      const original = pages('rows',1,true);
      const originalEdges = pages('edges',1,true);
      const [stdoutId,tailId] = cold.opcodeReceipt.writes.map(w => w.occurrence);
      const grown = edit(2,'5abcdefgh',1);
      assert.equal(grown.result.output,'abch');
      const receipt = grown.opcodeReceipt, rows = pages('rows',2,true), edges = pages('edges',2,true);
      assert.equal(receipt.newMemorySlots,5);
      const insertedId = receipt.writes[0].occurrence;
      assert.deepEqual(receipt.writes.map(w => [w.stream,w.offset,w.length,w.occurrence]),
        [[2,0,1,insertedId],[1,1,2,stdoutId],[2,3,1,tailId]]);
      assert.ok(insertedId > original.length && rows[insertedId-1].order < rows[stdoutId-1].order);
      assert.equal(rows[stdoutId-1].previousEffect,insertedId);
      const load = original.find(r => r.edgeCount === 3 && r.source &&
        copyWrite.slice(r.source.start,r.source.end) === '*bits(u16*, data + 2)');
      assert.ok(load);
      const reader = rows[load.id-1];
      assert.equal(reader.detail % 2,1);
      const bytes = edges.slice(reader.firstEdge+1,reader.firstEdge+3);
      assert.equal(bytes.length,2);
      for (const [i,edge] of bytes.entries()) {
        const lane = rows[edge.producer-1], copy = rows[lane.operation-1];
        assert.equal(edge.consumer,reader.id);
        assert.equal(lane.detail,reader.detail+i);
        assert.ok(lane.id > original.length && lane.order < reader.order);
        assert.ok(rows[edges[lane.firstEdge].producer-1].order < copy.order && copy.order < lane.order);
      }
      const dispatched = pages('dispatches',2,true);
      assert.ok(dispatched.includes(reader.id) && dispatched.includes(insertedId));
      assert.ok(!dispatched.includes(tailId));
      assert.deepEqual(pages('rows',1,false),original);
      assert.deepEqual(pages('edges',1,false),originalEdges);
      const identical = edit(3,'5abcdefgh',2);
      assert.deepEqual(pages('rows',2,false),rows);
      assert.deepEqual(pages('edges',2,false),edges);
      assert.equal(identical.opcodeReceipt.reexecuted,0);
      assert.deepEqual(identical.opcodeReceipt.changes,[]);
      assert.deepEqual(pages('dispatches',3,true),[]);
      assert.deepEqual(identical.trace.rows,[]);
      const shrunk = edit(4,'0abcdefgh',3);
      assert.equal(shrunk.result.output,'cdh');
      const retired = pages('rows',4,true);
      for (const id of [insertedId,...bytes.map(e => e.producer)]) assert.equal(retired[id-1].active,false);
      const displayed = pages('rows',3,false);
      const displayedEdges = pages('edges',3,false);
      assert.equal(host.exports.tw_exec_graph_temporal_cancel(handle),1);
      assert.equal(host.exports.tw_exec_graph_opcode_preview_rows(handle,sourceRevision,4,0,1),0);
      assert.deepEqual(pages('rows',3,false),displayed);
      assert.deepEqual(pages('edges',3,false),displayedEdges);
    } finally { host.destroyExecution(handle); host.close(); }
  });
}
