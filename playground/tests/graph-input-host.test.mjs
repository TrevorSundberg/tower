import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {test} from 'node:test';
import {builtins, loadTowerBytes} from './compiler-fixtures.mjs';

const wasm = await readFile(process.env.TOWER_TEST_WASM || new URL('../../build/browser-wasi/tower.wasm', import.meta.url));
const source = await readFile(new URL('../../scaffolding/tests/whole_program_bulk_expression_fixture.tower', import.meta.url),'utf8');
const copyWrite = await readFile(new URL('../../scaffolding/tests/whole_program_copy_write_order_fixture.tower', import.meta.url),'utf8');
const callOrder = await readFile(new URL('../../scaffolding/tests/whole_program_call_order_fixture.tower', import.meta.url),'utf8');
const readBounds = await readFile(new URL('./fixtures/whole_program_read_bounds_fixture.tower', import.meta.url),'utf8');

test('byte splices project split UTF-8, binary removals and stderr onto browser text', async () => {
  const host = await loadTowerBytes(wasm,undefined,builtins.foundation);
  try {
    for (const fast of [false,true]) {
      const handle = host.compile(readBounds,{pointerBytes:4});
      try {
        const session = host.openGraphInput(handle,1,{fast});
        let revision = 0;
        function apply(image, edit) {
          const base = revision || undefined;
          session.begin(image,++revision,base,edit && {base,...edit});
          let reply;
          while (!reply) reply = session.step(revision,128);
          return reply;
        }
        const initial = apply('61é😀');
        assert.equal(initial.result.output,'é😀\0');
        const face = apply(undefined,{offset:4,removed:4,text:'😁'});
        assert.equal(face.result.output,'é😁\0');
        const marks = reply => reply.stream.outputChanges.map(c => [c.stream ?? 1,c.outputStart,c.outputEnd,c.textStart,c.textEnd]);
        assert.deepEqual(marks(face),[[1,5,6,1,3]]);
        for (const edit of [{base:1,offset:4},{base:2,offset:2**32+4}]) {
          assert.throws(() => session.begin(undefined,3,2,{...edit,removed:4,text:'😀'}),/Invalid byte splice/);
          assert.equal(session.inspectCandidate({sourceRevision:1,inputId:2,table:'rows',first:0,count:1}).items.length,1);
        }
        const tail = apply(undefined,{offset:8,removed:0,text:'x'});
        assert.equal(tail.result.output,'é😁\x01');
        assert.deepEqual(marks(tail),[[2,6,7,3,4]]);
        const undoTail = apply(undefined,{offset:8,removed:1,text:''});
        assert.equal(undoTail.result.output,face.result.output);
        assert.deepEqual(marks(undoTail),marks(tail));
        const split = apply(undefined,{offset:0,removed:2,text:'40'});
        assert.equal(split.result.output,'é�\0');
        const [removed] = split.stream.stdoutRemovals;
        assert.deepEqual([removed.start,removed.end,removed.previewHex],[4,6,'98 81']);
        const joined = apply(undefined,{offset:0,removed:2,text:'61'});
        assert.equal(joined.result.output,face.result.output);
        assert.deepEqual(marks(joined),[[1,4,6,1,3]]);
        const repeated = apply(undefined,{offset:4,removed:4,text:'😁'});
        assert.deepEqual(marks(repeated),[]);
        assert.equal(repeated.opcodeReceipt.reexecuted,0);
      } finally { host.destroyExecution(handle); }
    }
  } finally { host.close(); }
});

function opcodePages(session, sourceRevision, ticket, table, candidate) {
  const count = table === 'rows' ? 128 : 512, items = [];
  for (let first=0;;first+=count) {
    const args = {sourceRevision,table,first,count};
    const page = candidate ? session.inspectCandidate({...args,inputId:ticket})
      : session.inspect({...args,displayedStreamId:ticket});
    items.push(...page.items);
    if (page.items.length < count) return items;
  }
}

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
      // An out-of-range page stays empty. Wrapping its first offset to
      // 32 bits would instead return the first live row.
      const wide = first => session.inspectCandidate({sourceRevision:17,inputId:1,table:'rows',first,count:1});
      for (const first of [2**32,Number.MAX_SAFE_INTEGER,2n**53n,'18446744073709551615'])
        assert.deepEqual(wide(first).items,[]);
      for (const first of [2**53,1.5,-1n,'1e3','18446744073709551616'])
        assert.throws(() => wide(first), /Invalid opcode page/);
      assert.deepEqual(page(1,'dispatches').items,[]);
      const edited = run(2,'(2+8)*(7-4)',1);
      assert.deepEqual(session.inspect({sourceRevision:17,displayedStreamId:1,table:'rows',first:2**32,count:1}).items,[]);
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
      // A trap is a program result. The repaired revision reports it, keeps
      // its pages and is the base for the next edit.
      const trapped = run(4,'(2+3)/(7-4)',3);
      assert.equal(trapped.result.status,'error');
      assert.match(trapped.result.error,/Unexpected expression token/);
      assert.equal(trapped.opcodeReceipt.mode,'repair');
      assert.equal(trapped.opcodeReceipt.trap?.message,'Unexpected expression token');
      assert.ok(page(4,'rows').items.length > 0);
      assert.deepEqual(session.inspect({sourceRevision:17,displayedStreamId:3,table:'dispatches',first:0,count:1}).items,[]);
      const fixed = run(5,'(2+3)*(7-4)',4);
      assert.equal(fixed.result.output,'15\n');
      assert.equal(fixed.opcodeReceipt.mode,'repair');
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
      const pages = (table,ticket,candidate) => opcodePages(session,sourceRevision,ticket,table,candidate);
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

  test(`Graph preserves later loop writes across insertion and undo at guest width ${pointerBytes}`, async t => {
    const host = await loadTowerBytes(wasm,undefined,builtins.foundation);
    const handle = host.compile(callOrder,{pointerBytes}), revision = 17;
    try {
      const session = host.openGraphInput(handle,revision,{opcodes:true});
      function freshEffects(input) {
        const fresh = host.compile(callOrder,{pointerBytes});
        try {
          host.setStdin(fresh,input);
          host.enableSourceTrace(fresh,revision);
          const effects = [];
          let step;
          do {
            step = host.execute(fresh,37,(bytes,offset) => {
              assert.ok(Number.isInteger(offset), 'expected an ordinary stdout write');
              effects.push({stream:1,offset,length:bytes.length,bytes:Buffer.from(bytes).toString('hex')});
            },true);
          } while (step.status === 'executing');
          assert.equal(step.status,'done');
          const trace = host.sourceTrace(fresh);
          assert.equal(trace.omitted,0);
          const calls = trace.calls.filter(c => c.name === 'platform_write');
          assert.equal(calls.length,effects.length);
          return effects.map((effect,i) => {
            assert.equal(calls[i].occurrence,i+1);
            assert.equal(calls[i].outputStart,effect.offset);
            return {...effect,ordinal:calls[i].occurrence};
          });
        } finally { host.destroyExecution(fresh); }
      }
      function sequence(receipt, output, candidate, oracle) {
        const {input} = receipt;
        assert.equal(receipt.version,2);
        assert.equal(receipt.revision,revision);
        assert.equal(receipt.backend,'graph');
        assert.equal(receipt.outputBytes,output.length);
        assert.equal(output.length,oracle.reduce((total,effect) => total+effect.length,0));
        const rows = opcodePages(session,revision,input,'rows',candidate);
        const ids = opcodePages(session,revision,input,'dispatches',candidate);
        const effects = receipt.writes.map(({occurrence,stream,offset,length},i) => {
          const write = rows[occurrence-1], call = rows[write.invocation-1];
          assert.ok(write.active && call.active);
          if (i) assert.equal(write.previousEffect,receipt.writes[i-1].occurrence);
          const observed = {stream,offset,length,bytes:output.subarray(offset,offset+length).toString('hex'),ordinal:call.detail};
          assert.deepEqual(observed,oracle[i]);
          const dispatched = ids.filter(id => id === call.id || rows[id-1].invocation === call.id);
          return {...observed,call:call.id,write:occurrence,predecessor:write.previousEffect,dispatched};
        });
        assert.equal(effects.length,oracle.length);
        return effects;
      }
      let previous, initial;
      for (const [i,input] of ['Bxy','axy','Bxy','Bxy'].entries()) {
        const ticket = i+1;
        session.begin(input,ticket,previous?.ticket);
        let reply;
        while (!reply) reply = session.step(ticket,37);
        if (previous) {
          // Beginning this ticket acknowledged the previous one. Read the accepted export
          // while the new candidate is held, including the final undo on ticket three.
          const e = host.exports, ptr = e.tw_exec_graph_temporal_receipt(handle);
          assert.ok(ptr);
          const memory = Buffer.from(e.memory.buffer);
          const receipt = JSON.parse(memory.toString('utf8',ptr,memory.indexOf(0,ptr)));
          assert.equal(receipt.input,previous.ticket);
          const output = Buffer.from(new Uint8Array(e.memory.buffer,e.tw_exec_graph_temporal_output(handle),receipt.outputBytes));
          const accepted = sequence(receipt,output,false,previous.oracle);
          assert.deepEqual(accepted,previous.candidate);
          t.diagnostic(JSON.stringify({...previous,accepted}));
        }
        if (i === 3) {
          assert.equal(reply.opcodeReceipt.reexecuted,0);
          break;
        }
        const oracle = freshEffects(input);
        const candidate = sequence(reply.opcodeReceipt,Buffer.from(reply.result.output),true,oracle);
        if (i === 0) initial = candidate;
        else {
          const later = candidate.slice(-initial.length);
          assert.deepEqual(later.map(e => [e.call,e.write,e.dispatched]),initial.map(e => [e.call,e.write,[]]));
          if (i === 1) {
            assert.equal(candidate.length,initial.length+1);
            assert.ok(initial.every(e => e.write !== candidate[0].write && e.call !== candidate[0].call));
          } else assert.deepEqual(candidate,initial);
        }
        previous = {pointerBytes,ticket,input,guest:reply.opcodeReceipt.reexecuted,oracle,candidate};
      }
    } finally { host.destroyExecution(handle); host.close(); }
  });
}
