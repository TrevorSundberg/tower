// The worker owns one Tower history per execution product. This bridge lends
// actual guest bytes during admission. Only copied receipts cross the worker.
let moduleReady;
export async function createStreamHistory(key, source) {
  moduleReady ??= WebAssembly.compileStreaming(fetch('./stream_history.wasm')).catch(error => {
    moduleReady = undefined;
    throw error;
  });
  const instance = await WebAssembly.instantiate(await moduleReady, {tower:{
    trap(){ throw new Error('Stream history trapped'); },
  }});
  const api = instance.exports;
  api.tower_main();
  const owner = api.stream_open();
  if (!owner) throw new Error('Cannot open stream history');
  let accepted = false, chunks, bytes;
  function upload(size) {
    const ptr = api.stream_buffer(owner,size);
    if (!ptr) throw new Error('Cannot allocate stream history input');
    return new Uint8Array(api.memory.buffer,ptr,size);
  }
  return {
    key, source, close(){ api.stream_close(owner); },
    begin(){ chunks=[]; bytes=0; api.stream_begin(owner); },
    output(data){ chunks.push(data.slice()); bytes+=data.length; },
    imports:{
      tower_stream_enter(context, site, input, count, output, table, size) {
        const memory = context.memory(), n = Number(count), literal = Number(size);
        const span = api.stream_admission_size(BigInt(count),BigInt(size));
        input=Number(input); table=Number(table);
        if (span >= 0 && input + n <= memory.length && table + literal <= memory.length) {
          const dst = upload(span);
          dst.set(memory.subarray(input,input+n));
          dst.set(memory.subarray(table,table+literal),n);
        } else upload(0);
        const hit = api.stream_enter(owner,Number(site),BigInt(input),span < 0 ? -1 : n,BigInt(output),BigInt(table),literal);
        if (hit < 0) throw new Error('Cannot grow stream history');
        return hit;
      },
      tower_stream_read(_context, address, value, table){ api.stream_observe(owner,BigInt(address),value,0,Number(table)); },
      tower_stream_write(_context, address, value){ api.stream_observe(owner,BigInt(address),value,1,0); },
      tower_stream_byte(_context, i){ return api.stream_byte(owner,Number(i)); },
    },
    finish() {
      const data = upload(bytes);
      let at = 0;
      for (const chunk of chunks) { data.set(chunk,at); at+=chunk.length; }
      if (!api.stream_finish(owner)) throw new Error('Cannot commit stream snapshot');
      const ranges=[];
      for(let i=0;i<api.stream_edge_count(owner);i+=2) ranges.push([api.stream_edge(owner,i),api.stream_edge(owner,i+1)]);
      const receipt = {retained:accepted, entered:api.stream_entries(owner), reused:api.stream_reused(owner),
        reads:api.stream_reads(owner), writes:api.stream_writes(owner), previousBytes:api.stream_previous_size(owner),
        bytes, ranges, retainedBytes:api.stream_retained_bytes(owner)};
      chunks=undefined; accepted=true;
      return receipt;
    },
  };
}
