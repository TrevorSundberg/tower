// Wasm32 transport for scaffolding/host/native_generic_entry.tower. Every
// occurrence, range and dispatch count comes from the linked Tower session.
import {locateOutputChanges, removedBytePreview, sourceFileOffset} from './offsets.mjs';
const encoder = new TextEncoder();
const decoder = new TextDecoder();
const methods = ['open','close','record','splice','image','accept','discard','problem',
  'same_writes','input_changed','display_effects','stream_location',
  'metrics','write','write_slots','display_base','display_slots','next_write','next_recorded','dispatch','location','change','other_prefix','previous_bytes','preview_bytes','trap','trap_results'].map(name => 'tw_native_'+name);

function wasmWord(n, name, minimum = 0) {
  if (!Number.isInteger(n) || n < minimum || n > 0xffffffff) throw Error('Invalid compiled temporal '+name);
  return n;
}

// Translate the two ordered streams to the combined text pane. Coordinates
// supplied by the guest refer to its own stream, including writes hidden by
// the display limit. A stream switch removes and inserts at one display slot.
function displayEdits(changes) {
  const delta = [0,0], edits = [], ranges = [];
  for (let i = 0; i < changes.length;) {
    const first = changes[i];
    let end = i+1;
    while (end < changes.length && changes[end].occurrence === first.occurrence) end++;
    for (let j = i; j < end; j++) {
      const c = changes[j], other = 2-c.stream;
      ranges.push({...c,previous:c.oldStart+c.otherPrefix,position:c.newStart+c.otherPrefix+delta[other]});
    }
    if (end === i+2 && first.stream !== changes[i+1].stream) {
      const removed = ranges[i], added = ranges[i+1];
      edits.push({previous:removed.previous,position:added.position,oldLength:removed.oldLength,bytes:added.bytes});
    } else {
      for (let j = i; j < end; j++) edits.push(ranges[j]);
    }
    for (; i < end; i++) delta[changes[i].stream-1] += changes[i].newLength-changes[i].oldLength;
  }
  return {delta,edits,ranges};
}

const displayLimit = 65536;

// Each visible interval contains complete accepted writes. A replacement
// inside a clipped transcript seeks its interval without enumerating writes.
function visibleOffset(intervals, at) {
  if (!intervals) return at;
  let lo = 0, hi = intervals.length;
  while (lo < hi) {
    const mid = lo+Math.floor((hi-lo)/2);
    if (intervals[mid].end <= at) lo = mid+1; else hi = mid;
  }
  const block = intervals[lo];
  return block && block.start <= at ? block.display+at-block.start : undefined;
}

// A removal's seam can be the end of a visible interval: the next byte may be
// hidden or absent. Adjacent visible writes share one interval.
function visibleSeam(intervals, at) {
  if (!intervals) return at;
  let lo = 0, hi = intervals.length;
  while (lo < hi) {
    const mid = lo+Math.floor((hi-lo)/2);
    if (intervals[mid].end < at) lo = mid+1; else hi = mid;
  }
  const block = intervals[lo];
  return block && block.start <= at ? block.display+at-block.start : undefined;
}

function patchBytes(base, edits, size) {
  const bytes = new Uint8Array(size);
  let old = 0, next = 0;
  for (const edit of edits) {
    const kept = edit.previous-old;
    if (kept < 0 || next+kept !== edit.position) throw Error('Inconsistent compiled output coordinates');
    bytes.set(base.subarray(old,edit.previous),next);
    bytes.set(edit.bytes,edit.position);
    next = edit.position+edit.bytes.length;
    old = edit.previous+edit.oldLength;
  }
  if (next+base.length-old !== size) throw Error('Inconsistent compiled output size');
  bytes.set(base.subarray(old),next);
  return bytes;
}

// The regular output pane omits a whole write if it exceeds the remaining
// display budget. Re-evaluate that UI rule on a size change across the limit.
// Source dispatches and stream marks always come from the Tower candidate.
function renderWrites(guest, ranges, total, coldChanges) {
  const bytes = new Uint8Array(Math.min(total,displayLimit)), intervals = [];
  let raw = 0, visible = 0, visited = 0, change = 0;
  const slots = guest.writeSlots();
  while (visited < slots && visible < bytes.length) {
    const write = guest.writeAt(visited++);
    const first = change;
    let size = write.size;
    while (change < ranges.length && ranges[change].occurrence === write.occurrence) {
      size += ranges[change].newLength-ranges[change].oldLength;
      change++;
    }
    if (size && visible+size <= bytes.length) {
      coldChanges?.push({site:write.span,occurrence:write.occurrence,stream:write.stream,streamStart:write.offset,
        outputStart:visible,outputEnd:visible+size});
      const block = intervals.at(-1);
      if (block?.end === raw) block.end += size;
      else intervals.push({start:raw,end:raw+size,display:visible});
      bytes.set(write.prefix(Math.min(size,write.size)),visible);
      for (let j = first; j < change; j++) {
        if (ranges[j].bytes.length) bytes.set(ranges[j].bytes,visible+ranges[j].position-raw);
      }
      visible += size;
    }
    raw += size;
  }
  return {bytes:bytes.subarray(0,visible),intervals:total > displayLimit ? intervals : null,visited};
}

export function compiledDisplay(guest, receipt, previous, id, sourceRevision) {
  const {stats,dispatch} = receipt;
  if (previous && receipt.baseWrites) {
    const writes = receipt.baseWrites;
    previous = {...previous,writes,ordinals:new Map(writes.map((write,index) => [write.occurrence,index]))};
  }
  const {delta,edits,ranges} = displayEdits(receipt.changes ?? []);
  const stdout = stats.stdoutBytes+delta[0], total = stdout+stats.stderrBytes+delta[1];
  const resized = edits.some(change => change.oldLength !== change.bytes.length);
  const removals = [], outputChanges = [];
  let view;
  if (!previous || (resized && (previous.intervals || total > displayLimit))) {
    view = renderWrites(guest,ranges,total,previous ? undefined : outputChanges);
  } else {
    const intervals = previous.intervals;
    const patches = intervals ? edits.flatMap(edit => {
      const position = visibleOffset(intervals,edit.position);
      return position === undefined ? [] : [{...edit,position,previous:position}];
    }) : edits;
    view = {intervals,visited:0,bytes:patches.length ? patchBytes(previous.bytes,patches,intervals ? previous.bytes.length : total) : previous.bytes};
  }
  view.id = id;
  view.writes = guest.displayEffects(stats.writes,previous?.writes);
  const reused = previous && previous.writes === view.writes;
  view.ordinals = reused ? previous.ordinals : new Map();
  view.stdoutCount = reused ? previous.stdoutCount : 0;
  if (!reused) view.writes.forEach((w,i) => {
    view.ordinals.set(w.occurrence,i);
    if (w.stream === 1) view.stdoutCount++;
  });
  view.text = view.bytes === previous?.bytes ? previous.text : decoder.decode(view.bytes);
  for (const c of ranges) {
    const start = visibleOffset(view.intervals,c.position);
    if (c.newLength && start !== undefined) outputChanges.push({site:c.span,occurrence:c.occurrence,stream:c.stream,
      outputStart:start,outputEnd:start+c.newLength,streamStart:c.newStart});
    if (c.oldLength > c.newLength) {
      const displayStart = visibleOffset(previous.intervals,c.previous);
      const last = visibleOffset(previous.intervals,c.previous+c.oldLength-1);
      const displayEnd = last === undefined ? undefined : last+1;
      // An output edit is a splice: the removed bytes leave a seam in the new
      // output, and later writes keep their identity at shifted offsets.
      const outputPosition = visibleSeam(view.intervals,c.position);
      const previousRemoval = removals.at(-1);
      const effect = {start:c.oldStart,end:c.oldStart+c.oldLength,stream:c.stream,
        ordinal:previous.ordinals.get(c.occurrence),occurrence:c.occurrence,site:c.span};
      // Omitting a whole write at the display limit can make disjoint stream
      // ranges appear adjacent. Require both coordinates to join.
      if (displayStart !== undefined && previousRemoval?.displayEnd === displayStart &&
          previousRemoval.stream === c.stream && previousRemoval.end === effect.start &&
          previousRemoval.outputPosition === outputPosition) {
        previousRemoval.end = effect.end;
        previousRemoval.displayEnd = displayEnd;
        previousRemoval.effects.push(effect);
      } else {
        const removal = {...effect,displayStart,displayEnd,outputPosition,effects:[effect]};
        if (displayStart === undefined) {
          if (!c.oldPreview) throw Error('Missing bytes for hidden compiled removal');
          Object.assign(removal,removedBytePreview(c.oldPreview,c.oldLength));
        }
        removals.push(removal);
      }
    }
  }
  for (const removal of removals) {
    const {displayStart,displayEnd} = removal;
    if (displayStart !== undefined)
      Object.assign(removal,removedBytePreview(previous.bytes.subarray(displayStart,displayEnd)));
  }
  locateOutputChanges(view.bytes,view.text,outputChanges);
  const stdoutRemovals = removals.filter(change => change.stream === 1);
  // Project the same per-write fields as the Graph receipt. A stream
  // move supplies two byte ranges but only one write. Empty calls may
  // enter or leave the trace without producing any byte range.
  const changed = new Map(), stdoutEdges = [];
  function effect(id) {
    if (changed.has(id)) return changed.get(id);
    const before = previous?.ordinals.get(id), after = view.ordinals.get(id);
    const row = {ordinal:after ?? before,before:before !== undefined,after:after !== undefined};
    if (row.before) {
      const old = previous.writes[before];
      Object.assign(row,{previousStream:old.stream,previousOffset:old.offset,previousLength:old.length,
        previousOccurrence:id,previousSpan:old.span});
    }
    if (row.after && view.writes[after].stream === 2) row.stderrEdges = [];
    changed.set(id,row);
    return row;
  }
  if (!reused) {
    for (const w of previous?.writes ?? []) if (!view.ordinals.has(w.occurrence)) effect(w.occurrence);
    for (const w of view.writes) {
      const prior = previous?.ordinals.get(w.occurrence);
      if (prior === undefined || previous.writes[prior].stream !== w.stream ||
          previous.writes[prior].length !== w.length) effect(w.occurrence);
    }
  }
  for (const range of ranges) effect(range.occurrence);
  for (const mark of outputChanges) {
    const edges = mark.stream === 2 ? effect(mark.occurrence).stderrEdges : stdoutEdges;
    edges.push(mark.outputStart,mark.outputEnd);
  }
  const effectChanges = [...changed.values()];
  if (!reused) effectChanges.sort((a,b) => a.ordinal-b.ordinal);
  const repaired = receipt.inputChanged || stats.executed !== 0;
  const stream = {mode:'wholeProgramTemporal',backend:'llvm',version:2,executionMode:previous ? repaired ? 'repair' : 'noop' : 'fresh',
    revision:id,sourceRevision,previousRevision:previous?.id,retained:!!previous,newSteps:stats.executed,
    reusedSteps:stats.occurrences-stats.executed,reads:stats.reads,writes:view.stdoutCount,effects:view.writes,
    bytes:stdout,previousBytes:previous ? stats.stdoutBytes : 0,
    displayBytes:view.bytes.length,historyBytes:stats.history,recorderRowsChecked:stats.inspected,consumerEdgesChecked:stats.edges,
    validatedInputBytes:stats.validated,presentationWritesInspected:view.visited,outputChanges,outputRemovals:removals,
    stdoutRemovals,stdoutRemoval:stdoutRemovals[0],
    stdoutEdges,effectChanges,byteChanges:ranges.map(({occurrence,stream,oldStart,oldLength,newStart,newLength,span}) =>
      ({occurrence,stream,oldStart,oldLength,newStart,newLength,span}))};
  const call = {id:1,occurrence:1,name:'compiled entry',mode:previous ? 'replay' : 'full'};
  const trace = {revision:id,opcodeVersion:2,mapped:true,calls:dispatch.length ? [call] : [],
    rows:dispatch.map(({span,occurrence})=>({span,occurrence,invocation:1,event:'opcode',count:1})),omitted:stats.executed-dispatch.length};
  const opcodeReceipt = {revision:sourceRevision,writes:view.writes};
  if (reused && !receipt.baseWrites) opcodeReceipt.writeBase = previous.id;
  // A guest trap is this revision's result. The session keeps its history,
  // so the next edit repairs from the trapped revision like any other.
  const trap = receipt.trap;
  if (trap) opcodeReceipt.trap = trap;
  return {view,reply:{stream,trace,opcodeReceipt,result:{status:trap ? 'error' : 'done',error:trap ? trap.message : '',output:view.text,
    steps:stats.executed,outputTruncated:total>displayLimit}}};
}

// The host object that implements the temporal object profile's tw_native_*
// transport. An object of any other profile has no host on this page.
const opcodeHostFiles = {'tower.temporal.opcodes.v2':'./native_generic_host.a'};
export function opcodeHostFile(profile) {
  const file = opcodeHostFiles[profile];
  if (!file) throw Error('No compiled temporal host for profile '+profile);
  return file;
}

export function linkOpcodeGuest(compiler, object, host, math) {
  return compiler.linkReactor({'guest.o':object,'host.a':host,'frame-math.o':math}, ['tower-wasm-ld','--no-entry','--stack-first',
    '-z','stack-size=2097152','--export-memory','--export=malloc','--export=free',
    ...methods.map(name => '--export='+name),'--allow-undefined','guest.o','host.a','frame-math.o','-o','tower-output.bin']);
}

function inputBytes(data) {
  if (typeof data === 'string') return encoder.encode(data);
  if (!(data instanceof Uint8Array)) throw Error('Compiled temporal input must contain UTF-8 text or bytes');
  return data;
}

export async function openOpcodeGuest(binary, sourceMap) {
  const files = [...(sourceMap?.files ?? [])].sort((a,b) => a.base-b.base);
  let e, owner, scratch, capacity = 0, stopped, pending = 0, refreshWrites = false;
  const memory = () => new Uint8Array(e.memory.buffer);
  const words = (ptr, count) => new Uint32Array(e.memory.buffer,ptr >>> 0,count);
  function message(ptr) {
    const bytes = memory(), end = bytes.indexOf(0,ptr >>> 0);
    return ptr && end >= 0 ? decoder.decode(bytes.subarray(ptr >>> 0,end)) : 'Compiled temporal operation failed';
  }
  const module = await WebAssembly.compile(binary);
  const imports = {tower:{trap(ptr) { throw Error(message(ptr)); }},
    env:{platform_write() { throw Error('Unexpected write outside the compiled temporal session'); }}};
  e = (await WebAssembly.instantiate(module,imports)).exports;
  // Guest traps are ordinary results. An exception from the host can
  // leave a partial repair. Never call that instance again or replace
  // the accepted run with a new recording.
  function guarded(run, preview = false) {
    if (stopped) throw stopped;
    if (!owner) throw kept('Compiled temporal session is closed');
    try { return run(); }
    catch (error) {
      if (error.kept && preview && pending) {
        // A transport allocation or range read failed after a successful
        // prepare. Release the unshown candidate before another edit.
        try { discardPending(pending); }
        catch (failure) { error = Error(error.message+' · '+failure.message, {cause:failure}); }
      }
      if (error.kept) throw error;
      owner = pending = 0;
      e = undefined;
      stopped = Error('The compiled temporal host stopped · '+error.message, {cause:error});
      throw stopped;
    }
  }
  const kept = text => Object.assign(Error(text),{kept:true});
  function check(ok, operation) {
    if (ok) return;
    const problem = e.tw_native_problem(owner);
    if (problem) throw Error(operation+' · '+message(problem));
    throw kept(operation);
  }
  function discardPending(id) {
    check(e.tw_native_discard(owner,id),'Cannot discard compiled repair');
    pending = 0;
    refreshWrites = true;
  }
  function buffer(size) {
    if (size > capacity) {
      const p = e.malloc(size) >>> 0;
      if (!p) throw kept('Unable to allocate Wasm temporal transport buffer');
      if (scratch) e.free(scratch);
      scratch = p; capacity = size;
    }
    return scratch;
  }
  function upload(bytes) {
    const p = buffer(Math.max(bytes.length,1));
    memory().set(bytes,p);
    return [p,bytes.length];
  }
  function location(pointer) {
    if (!pointer) return null;
    const [site,start,end] = words(pointer,3);
    let lo = 0, hi = files.length;
    while (lo < hi) {
      const mid = lo+Math.floor((hi-lo)/2);
      if (files[mid].base <= start) lo = mid+1; else hi = mid;
    }
    const file = files[lo-1];
    return file && end <= file.base+file.length ? {site,file:file.path,start:sourceFileOffset(file,start),end:sourceFileOffset(file,end)} : null;
  }
  function metrics() {
    const p = buffer(52);
    check(e.tw_native_metrics(owner,p),'Cannot read compiled temporal counts');
    const [accepted,pending,occurrences,executed,inspected,edges,validated,history,writes,changes,stdoutBytes,stderrBytes,reads] = words(p,13);
    return {accepted,pending,occurrences,executed,inspected,edges,validated,history,writes,changes,stdoutBytes,stderrBytes,reads};
  }
  // The prepared or accepted run ended at a guest trap.
  function trapped() {
    const p = buffer(8);
    if (!e.tw_native_trap(owner,p)) return undefined;
    const [text,offset] = words(p,2);
    return {message:message(text),offset};
  }
  function writeAt(index) {
    const p = buffer(24);
    check(e.tw_native_display_base(owner,wasmWord(index,'write index'),p),'Cannot read compiled display write');
    const [occurrence,stream,offset,data,size,source] = words(p,6);
    return {occurrence,stream,offset,size,span:location(source),prefix:limit=>memory().slice(data,data+Math.min(size,limit))};
  }
  function recorded(traceLimit, collectWrites) {
    const trap = trapped();
    const stats = metrics(), writes = [], dispatch = [];
    let previous = 0;
    while (dispatch.length < Math.min(stats.executed,traceLimit)) {
      const occurrence = e.tw_native_next_recorded(owner,previous) >>> 0;
      if (occurrence <= previous) throw Error('Missing cold compiled dispatch');
      dispatch.push({occurrence,span:location(e.tw_native_location(owner,occurrence))});
      previous = occurrence;
    }
    if (collectWrites) {
      const sparse = stats.writes !== (e.tw_native_write_slots(owner) >>> 0);
      let slot = 0;
      for (let i = 0; i < stats.writes; i++) {
        const next = sparse ? e.tw_native_next_write(owner,slot) >>> 0 : slot+1;
        if (next <= slot) throw Error('Missing recorded compiled write');
        const {prefix,size,...write} = writeAt(next-1);
        writes.push({...write,bytes:prefix(size)});
        slot = next;
      }
    }
    return {stats,writes,dispatch,trap};
  }
  function effects(count) {
    // NativeDisplayEffect is five wasm32 words. Include empty writes.
    const p = buffer(Math.max(1,wasmWord(count*20,'effect table size')));
    check(e.tw_native_display_effects(owner,p,count),'Cannot read compiled effect table');
    const rows = words(p,count*5);
    return Array.from({length:count},(_,i) => {
      const j = i*5;
      return {occurrence:rows[j],stream:rows[j+1],offset:rows[j+2],length:rows[j+3],span:location(rows[j+4])};
    });
  }
  owner = e.tw_native_open();
  if (!owner) throw Error('Cannot open compiled temporal session');
  check(e.tw_native_trap_results(owner),'Cannot report compiled guest traps');
  return {
    writeAt:index => guarded(() => writeAt(index),true),
    displayEffects(count,previous) {
      return guarded(() => {
        if (previous && e.tw_native_same_writes(owner)) return previous;
        return effects(count);
      },true);
    },
    writeSlots:() => guarded(() => e.tw_native_display_slots(owner) >>> 0),
    record(id, input, traceLimit = 4096, collectWrites = true) {
      wasmWord(id,'revision',1);
      wasmWord(traceLimit,'trace limit');
      const bytes = inputBytes(input);
      return guarded(() => {
        check(e.tw_native_record(owner,id,...upload(bytes)),'Cannot record compiled guest');
        return recorded(traceLimit,collectWrites);
      });
    },
    prepare(base,id,input,edit,traceLimit = 4096) {
      wasmWord(base,'base revision',1);
      wasmWord(id,'revision',1);
      wasmWord(traceLimit,'trace limit');
      if (edit) {
        if (edit.base !== undefined && edit.base !== base) throw Error('Compiled temporal edit has a stale base');
        wasmWord(edit.offset,'byte offset');
        wasmWord(edit.removed,'removed byte count');
      }
      const bytes = inputBytes(edit ? edit.text : input);
      if (pending) throw kept('A compiled temporal candidate is still pending');
      return guarded(() => {
        // Undo can recreate writes with new ids. Refresh the base as well
        // as the next view, even when the next edit changes no output.
        const baseWrites = refreshWrites ? effects(e.tw_native_write_slots(owner) >>> 0) : undefined;
        const ok = edit ? e.tw_native_splice(owner,base,id,edit.offset,edit.removed,...upload(bytes))
          : e.tw_native_image(owner,base,id,...upload(bytes));
        check(ok,'Cannot repair compiled guest');
        pending = id;
        const trap = trapped();
        const stats = metrics(), dispatch = [], changes = [];
        for (let i = 0; i < Math.min(stats.executed,traceLimit); i++) {
          const occurrence = e.tw_native_dispatch(owner,i) >>> 0;
          if (!occurrence) throw Error('Missing compiled dispatch');
          dispatch.push({occurrence,span:location(e.tw_native_location(owner,occurrence))});
        }
        for (let i = 0; i < stats.changes; i++) {
          const range = e.tw_native_change(owner,i);
          if (!range) throw Error('Missing compiled write range');
          const [occurrence,stream,oldStart,oldLength,newStart,newLength] = words(range,6);
          const p = buffer(Math.max(newLength,1));
          check(e.tw_native_preview_bytes(owner,id,i,p,newLength),'Cannot read provisional write bytes');
          // Only a clipped transcript can lack bytes for a removal preview.
          const removed = oldLength > newLength && stats.stdoutBytes+stats.stderrBytes > displayLimit
            ? e.tw_native_previous_bytes(owner,i) >>> 0 : 0;
          changes.push({occurrence,stream,oldStart,oldLength,newStart,newLength,bytes:memory().slice(p,p+newLength),
            oldPreview:removed ? memory().slice(removed,removed+Math.min(oldLength,32)) : undefined,
            otherPrefix:e.tw_native_other_prefix(owner,i) >>> 0,
            span:location(e.tw_native_stream_location(owner,occurrence,stream))});
        }
        return {stats,dispatch,changes,trap,baseWrites,inputChanged:!!e.tw_native_input_changed(owner)};
      },true);
    },
    accept(id) {
      wasmWord(id,'revision',1);
      guarded(() => {
        check(e.tw_native_accept(owner,id),'Cannot publish compiled repair');
        pending = 0;
        refreshWrites = false;
      });
    },
    discard(id) {
      wasmWord(id,'revision',1);
      guarded(() => discardPending(id));
    },
    close() {
      if (!owner) return;
      if (scratch) e.free(scratch);
      e.tw_native_close(owner); owner = 0;
    },
  };
}
