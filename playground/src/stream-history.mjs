// The worker owns one Tower history per execution product. This bridge lends
// actual guest bytes during admission. Only copied receipts cross the worker.
let moduleReady;
export async function createStreamHistory(key, source) {
  moduleReady ??= WebAssembly.compileStreaming(fetch('./stream_history.wasm')).catch(error => {
    moduleReady = undefined;
    throw error;
  });
  let memory;
  const instance = await WebAssembly.instantiate(await moduleReady, {env:{
    stream_guest_byte(address) {
      const index = Number(address);
      return index >= 0 && index < memory.length ? memory[index] : -1;
    },
  },tower:{
    trap(){ throw new Error('Stream history trapped'); },
  }});
  const api = instance.exports;
  api.tower_main();
  const owner = api.stream_open();
  if (!owner) throw new Error('Cannot open stream history');
  let accepted = false, bytes, previousBytes = 0;
  return {
    key, source, close(){ api.stream_close(owner); },
    begin(){ bytes=0; api.stream_begin(owner); },
    output(data){ bytes+=data.length; },
    imports:{
      tower_stream_enter(context, site, input, count, output, table, size) {
        memory = context.memory();
        let hit;
        try { hit = api.stream_enter(owner,Number(site),BigInt(input),BigInt(count),BigInt(output),BigInt(table),BigInt(size)); }
        finally { memory = undefined; }
        if (hit < 0) throw new Error('Cannot grow stream history');
        return hit;
      },
      tower_stream_read(_context, address, value, table){ api.stream_observe(owner,BigInt(address),value,0,Number(table)); },
      tower_stream_write(_context, address, value){ api.stream_observe(owner,BigInt(address),value,1,0); },
      tower_stream_store_count(){ return api.stream_store_count(owner); },
      tower_stream_offset(context,i){ const offset=api.stream_offset(owner,Number(i)); return context.pointerBytes===8 ? offset : Number(offset); },
      tower_stream_byte(_context, i){ return api.stream_byte(owner,Number(i)); },
    },
    finish() {
      // Commit the observed calls and trim retired ordinals. No stdout image
      // is submitted to the history or compared to a previous rendering.
      if (!api.stream_finish(owner)) throw new Error('Cannot commit stream history');
      const receipt = {retained:accepted, entered:api.stream_entries(owner), reused:api.stream_reused(owner),
        replayedStores:api.stream_replay_stores(owner), reads:api.stream_reads(owner), writes:api.stream_writes(owner), previousBytes,
        bytes, retainedBytes:api.stream_retained_bytes(owner)};
      previousBytes=bytes; accepted=true;
      return receipt;
    },
  };
}
