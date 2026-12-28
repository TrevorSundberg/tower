import {removedBytePreview} from './offsets.mjs';

// The worker owns one Tower history per execution product. This bridge lends
// actual guest bytes during admission. Only copied receipts cross the worker.
let moduleReady;
export async function createStreamHistory(key, source) {
  moduleReady ??= WebAssembly.compileStreaming(fetch('./stream_history.wasm')).catch(error => {
    moduleReady = undefined;
    throw error;
  });
  let memory, guest;
  const instance = await WebAssembly.instantiate(await moduleReady, {env:{
    stream_guest_byte(address) {
      const index = Number(address);
      if (index >= 0 && index < memory.length) return memory[index];
      const byte = guest.workerBuffer?.(index, 1);
      if (!byte) return -1;
      const value = byte[0];
      memory = guest.memory();
      return value;
    },
  },tower:{
    trap(){ throw new Error('Stream history trapped'); },
  }});
  const api = instance.exports;
  api.tower_main();
  const owner = api.stream_open();
  if (!owner) throw new Error('Cannot open stream history');
  let accepted = false, traced = false, previousTraced = false, bytes, previousBytes = 0;
  let pendingId = null;
  return {
    key, source, close(){ api.stream_close(owner); },
    begin(traceWrites, displayedId){
      if (pendingId !== null && pendingId === displayedId) {
        previousBytes = traced ? api.stream_previous_size(owner) : bytes;
        api.stream_accept_stdout?.(owner);
        previousTraced = traced;
        accepted = true;
      }
      pendingId = null;
      bytes = 0;
      traced = traceWrites && !!api.stream_accept_stdout;
      api.stream_begin(owner);
    },
    output(data){
      const start = bytes;
      if (traced && data.length) {
        const pointer = api.stream_stdout_buffer(owner,data.length);
        if (!pointer) throw new Error('Cannot reserve temporal stdout write');
        new Uint8Array(api.memory.buffer,pointer,data.length).set(data);
        if (!api.stream_stdout_store(owner,data.length)) throw new Error('Cannot record temporal stdout write');
      }
      bytes += data.length;
      return start;
    },
    imports:{
      tower_stream_enter(context, site, input, count, output, table, size) {
        memory = context.memory();
        guest = context;
        let hit;
        try { hit = api.stream_enter(owner,Number(site),BigInt(input),BigInt(count),BigInt(output),BigInt(table),BigInt(size)); }
        finally { memory = guest = undefined; }
        if (hit < 0) throw new Error('Cannot grow stream history');
        return hit;
      },
      tower_stream_read(_context, address, value, table){ api.stream_observe(owner,BigInt(address),value,0,Number(table)); },
      tower_stream_write(_context, address, value){ api.stream_observe(owner,BigInt(address),value,1,0); },
      tower_stream_store_count(){ return api.stream_store_count(owner); },
      tower_stream_offset(context,i){ const offset=api.stream_offset(owner,Number(i)); return context.pointerBytes===8 ? offset : Number(offset); },
      tower_stream_byte(_context, i){ return api.stream_byte(owner,Number(i)); },
    },
    finish(id) {
      if (!(api.stream_prepare ?? api.stream_finish)(owner)) throw new Error('Cannot prepare stream history');
      const receipt = {retained:accepted, entered:api.stream_entries(owner), reused:api.stream_reused(owner),
        replayedStores:api.stream_replay_stores(owner), reads:api.stream_reads(owner), writes:api.stream_writes(owner), previousBytes,
        bytes, retainedBytes:api.stream_retained_bytes(owner)};
      if (traced && previousTraced) {
        receipt.stdoutEdges = Array.from({length:api.stream_edge_count(owner)}, (_,i) => api.stream_edge(owner,i));
        const start = api.stream_previous_size(owner);
        if (start < previousBytes) {
          const removal = receipt.stdoutRemoval = {start,end:previousBytes};
          const ptr = api.stream_removed_stdout?.(owner);
          if (ptr) {
            Object.assign(removal,removedBytePreview(new Uint8Array(api.memory.buffer,ptr,previousBytes-start)));
          }
        }
      }
      pendingId = id;
      return receipt;
    },
  };
}
