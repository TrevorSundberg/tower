import {loadTower} from '/playground/src/tower-host.mjs';
import {loadLLVM, executeWasm} from '/playground/src/llvm-host.mjs';

const check = (condition, reason) => { if (!condition) throw Error(reason); };
const equal = (a,b,reason) => check(JSON.stringify(a) === JSON.stringify(b),reason);
const encoder = new TextEncoder();
const decoder = new TextDecoder();
const get = async path => {
  const response = await fetch(path);
  check(response.ok,path);
  return response;
};
const save = async (name,body) => check((await fetch('/'+name,{method:'POST',body})).ok,name);
const raw = async path => new Uint8Array(await (await get(path)).arrayBuffer());
const digest = async bytes => [...new Uint8Array(await crypto.subtle.digest('SHA-256',bytes))]
  .map(value => value.toString(16).padStart(2,'0')).join('');
const result = {agent:navigator.userAgent, fixtures:{}};

try {
  const reactor = await raw('/reactor.wasm');
  result.reactor = await digest(reactor);
  const exports = WebAssembly.Module.exports(new WebAssembly.Module(reactor));
  check(exports.some(item => item.name === 'tw_exec_fast_opcode_enable'),'Missing Fast export');
  const llvmBytes = await raw('/llvm.wasm');
  result.llvm = await digest(llvmBytes);
  const files = await (await get('/sources')).json();
  const builtins = Object.fromEntries(files.filter(file => /^\.tower\/(?:[^/]+|types\/[^/]+)\.tower$/.test(file.path))
    .map(file => [file.path.slice(7,-6),file.text]));
  const args = [undefined,builtins.foundation,builtins.foundation,builtins.bedrock,{tower:builtins.tower,builtins}];
  const host = await loadTower(reactor,...args);
  const llvm = await loadLLVM(llvmBytes,...args);
  host.configureModules({files});
  llvm.configureModules({files});
  const e = host.exports;
  function json(pointer) {
    check(pointer,'Missing ABI JSON pointer');
    const memory = new Uint8Array(e.memory.buffer);
    return JSON.parse(decoder.decode(memory.subarray(pointer,memory.indexOf(0,pointer))));
  }
  const revision = 100;
  const tables = {
    rows: [e.tw_exec_graph_opcode_rows,e.tw_exec_graph_opcode_preview_rows],
    edges: [e.tw_exec_graph_opcode_edges,e.tw_exec_graph_opcode_preview_edges],
    dispatches: [e.tw_exec_graph_opcode_dispatches,e.tw_exec_graph_opcode_preview_dispatches]};
  function inspect(handle, input) {
    return Object.fromEntries(Object.entries(tables).map(([table,[accepted,preview]]) => {
      const items = [];
      for (let first = 0; ; first += 17) {
        check(first < 10000,'Unbounded paging');
        const page = input === undefined
          ? json(accepted(handle,first,17))
          : json(preview(handle,revision,input,first,17));
        items.push(...page);
        if (page.length < 17) return [table,items];
      }
    }));
  }
  for (const [name, edits] of Object.entries({
    bulk_expression: [['(2+3)*(7-4)','15\n'],['(2+8)*(7-4)','30\n'],['(2+8)*(7-4)','30\n'],
      ['(2+3)*(7-4)','15\n'],['(2+3)*(9-4)','25\n'],['(2+3)*(7-4)','15\n']],
    parity: [['3','1'],['5','1'],['5','1'],['3','1']],
  })) {
    const text = files.find(file => file.path === '.tower/tests/whole_program_'+name+'_fixture.tower').text;
    const source = host.compile(text);
    const canonical = host.foundation(source).source;
    host.destroyExecution(source);
    const optimized = llvm.compile(canonical,{emit:'foundation'});
    const oracle = llvm.compile(canonical,{inspect:false});
    check(optimized.foundation && oracle.wasm && optimized.optimizationProfile,'Optimized artifacts unavailable');
    const prepared = host.prepareFoundationPackage(optimized.foundation,{optimizationProfile:optimized.optimizationProfile});
    const handle = prepared.handle;
    const maps = host.foundation(handle).sourceMap;
    check(e.tw_exec_fast_opcode_enable(handle,revision),'Fast enable failed on verified package');
    const fixture = result.fixtures[name] = {profile:optimized.optimizationProfile,
      pointerBytes:new DataView(prepared.bytecode.buffer,prepared.bytecode.byteOffset).getUint32(16,true),
      maps, source:await digest(encoder.encode(text)), fast:await digest(prepared.bytecode),
      wasm:await digest(oracle.wasm), revisions:[]};
    equal(fixture.pointerBytes,4,'Expected wasm32 package layout');
    await save(name+'.fast',prepared.bytecode);
    await save(name+'.wasm',oracle.wasm);
    await save(name+'.foundation',optimized.foundation);
    let prior;
    for (const [index,[stdin,wanted]] of [...edits,edits[1]].entries()) {
      const input = index+1;
      const bytes = encoder.encode(stdin);
      const request = e.tw_alloc(bytes.length);
      check(request,'Input allocation failed');
      try {
        new Uint8Array(e.memory.buffer).set(bytes,request);
        check(e.tw_exec_graph_temporal_begin(handle,revision,input,request,bytes.length),'Candidate begin failed');
      } finally { e.tw_free(request); }
      check(e.tw_exec_graph_temporal_trace(handle,4096),'Trace enable failed');
      let status;
      for (let step = 0; step < 10000; ++step) {
        status = e.tw_exec_graph_temporal_step(handle,97);
        if (status !== 1) break;
      }
      equal(status,2,'Candidate did not complete');
      const receipt = json(e.tw_exec_graph_temporal_preview(handle));
      equal(receipt.backend,'fast','Wrong backend');
      equal(receipt.version,2,'Wrong receipt version');
      const readOutput = pointer => decoder.decode(new Uint8Array(e.memory.buffer,pointer,receipt.outputBytes));
      const output = readOutput(e.tw_exec_graph_temporal_preview_output(handle));
      const fresh = await executeWasm(oracle,undefined,{stdin});
      equal(fresh.status,'done',fresh.error);
      equal(fresh.output,wanted,'Wrong fresh output');
      equal(output,fresh.output,'Fast and fresh LLVM output diverged');
      const preview = inspect(handle,input);
      check(preview.rows.length > 17 && preview.edges.length > 17,'Missing nonzero row or edge page');
      equal(preview.rows.length,receipt.occurrences,'Incomplete row table');
      equal(preview.edges.length,receipt.operandEdges,'Incomplete edge table');
      check(preview.rows.some(row => !row.recorder && Number.isInteger(row.pc)),'No Fast instruction rows');
      for (const id of preview.dispatches) check(Number.isInteger(preview.rows[id-1]?.pc),'Dispatch lacks Fast PC');
      equal(receipt.input,input,'Candidate ticket mismatch');
      const recorded = preview.rows.filter(row => !row.recorder && Number.isInteger(row.pc)).length;
      if (index === 0) equal(receipt.reexecuted,recorded,'Cold dispatch count disagrees with actual PC rows');
      else equal(receipt.reexecuted,preview.dispatches.length,'Repair dispatch count disagrees with dispatch page');
      const trace = host.sourceTrace(handle);
      if (index === 2) {
        equal(trace.rows,[],'Identical input marked source');
        equal(preview.dispatches,[],'Identical input dispatched a guest instruction');
        equal(receipt.changes,[],'Identical input marked output');
      }
      if (prior) equal(inspect(handle),prior.tables,'Pending candidate changed displayed tables');
      if (index === edits.length) {
        check(e.tw_exec_graph_temporal_cancel(handle),'Cancel failed');
        equal(inspect(handle),prior.tables,'Cancel changed displayed tables');
        const accepted = json(e.tw_exec_graph_temporal_receipt(handle));
        equal(accepted,prior.receipt,'Cancel changed displayed receipt');
        equal(decoder.decode(new Uint8Array(e.memory.buffer,e.tw_exec_graph_temporal_output(handle),accepted.outputBytes)),prior.output,'Cancel changed displayed output');
        fixture.canceled = {input,output};
      } else {
        check(e.tw_exec_graph_temporal_accept(handle),'Accept failed');
        equal(inspect(handle),preview,'Acknowledgment altered paged PCs or operands');
        prior = {stdin,output,receipt:json(e.tw_exec_graph_temporal_receipt(handle)),tables:preview,trace};
        fixture.revisions.push(prior);
      }
    }
    const [cold] = fixture.revisions;
    const coldRows = cold.tables.rows;
    const foundation = encoder.encode(optimized.foundation);
    const site = (id,pc,code) => {
      const row = coldRows[id-1];
      equal([row.id,row.pc,row.recorder],[id,pc,false],'Wrong occurrence or packed PC');
      const candidates = maps.files.filter(file => file.base <= row.source.start &&
        file.base + file.length >= row.source.end);
      equal(candidates.length,1,'Ambiguous reconstructed source range');
      const base = candidates[0].base;
      equal(decoder.decode(foundation.subarray(row.source.start-base,row.source.end-base)),
        code,'Wrong reconstructed Foundation operation');
      return row;
    };
    const operands = (run,id) => {
      const row = run.tables.rows[id-1];
      return run.tables.edges.slice(row.firstEdge,row.firstEdge+row.edgeCount)
        .map(edge => {
          equal(edge.consumer,id,'Edge belongs to another consumer');
          check(edge.producer < id && run.tables.rows[edge.producer-1],'Invalid operand occurrence');
          return edge.producer;
        });
    };
    const state = (run,id,dispatched) => {
      equal(run.tables.dispatches.includes(id),dispatched,'Unexpected dispatch for occurrence '+id);
      equal(run.tables.rows[id-1].pc,coldRows[id-1].pc,'Packed PC changed across input revisions');
      equal(operands(run,id),operands(cold,id),'Unexpected operand producer changes');
      if (!dispatched) equal(run.tables.rows[id-1],coldRows[id-1],'Reused row changed');
    };
    if (name === 'bulk_expression') {
      site(823,555,'v103 + v104');
      site(1001,631,'v112 - v113');
      site(1008,638,'v114 * v115');
      equal(operands(cold,1008),[1002,1007],'Product lost subtree operands');
      for (const index of [1,3,4,5]) {
        const run = fixture.revisions[index];
        const leftEdit = index <= 3;
        state(run,757,leftEdit);
        state(run,901,!leftEdit);
        state(run,823,leftEdit);
        state(run,1001,!leftEdit);
        state(run,1008,true);
        const opposite = leftEdit ? [997,998,999,1000,1001,1002] : [819,820,821,822,823,824];
        for (const id of opposite) state(run,id,false);
      }
      try {
        site(823,631,'v103 + v104');
        throw Error('Wrong-PC comparison unexpectedly passed');
      } catch (error) {
        equal(error.message,'Wrong occurrence or packed PC','Wrong-PC negative control failed');
        fixture.wrongPC = {occurrence:823,expected:631,actual:555,failed:true};
      }
    } else {
      site(300,155,'v37 & v64');
      site(305,160,'*v67 = v42;');
      site(312,167,'platform_write(v49, v68, v69)');
      equal(operands(cold,305),[304,301],'Output store lost converged value');
      for (const index of [1,3]) {
        const run = fixture.revisions[index];
        state(run,300,true);
        equal(run.tables.rows[299].value,coldRows[299].value,'Parity did not converge');
        for (const id of [301,305,312]) state(run,id,false);
        equal(run.receipt.changes,[],'Convergence marked output');
      }
    }
    host.destroyExecution(handle);
  }
  result.summary = Object.fromEntries(Object.entries(result.fixtures).map(([name,fixture]) =>
    [name,fixture.revisions.map(revision => revision.receipt.reexecuted)]));
} catch (error) {
  result.error = String(error.stack ?? error);
}
await save('result.json',JSON.stringify(result));
