// The same synchronous platform ABI as library/platform.tower. Browser hosts
// supply byte streams; no filesystem or network access is implied.
// MVP Wasm import/export descriptor for exactly () -> void, with no code body.
// A typed Wasm function lets the engine reject incompatible result types too;
// the older compiler's JSON signatures describe only the parameters.
const abortWasm = new WebAssembly.Instance(new WebAssembly.Module(Uint8Array.of(
  0,97,115,109,1,0,0,0,
  1,4,1,96,0,0,
  2,13,1,3,101,110,118,5,97,98,111,114,116,0,0,
  7,9,1,5,97,98,111,114,116,0,0
)),{env:{abort(){throw new WebAssembly.RuntimeError('Program aborted');}}}).exports.abort;
const abort = {
  wasm: abortWasm,
  validate(context,args){
    if(args.length!==0 || context.returnType!=='void')
      throw new Error("Unsupported signature for external function 'abort': expected fn(): void");
  },
};
// One UTF-8 cursor per execution. Reads can split a character across calls.
export function stdinReader(stdin = '') {
  // A recording session owns its cursor across rewind. Borrow its synchronous
  // file reader for this execution, including reads at EOF.
  if (typeof stdin === 'function') return stdin;
  if (typeof stdin !== 'string') throw new TypeError('stdin must be a string or a synchronous reader');
  if (!stdin.length) return undefined;
  const input = new TextEncoder().encode(stdin);
  let offset = 0;
  return destination => {
    const count = Math.min(destination.length, input.length - offset);
    destination.set(input.subarray(offset, offset + count));
    offset += count;
    return count;
  };
}

function guestBuffer(name, context, pointer, length) {
  const p = Number(pointer), n = Number(length), memory = context.memory();
  if (!Number.isSafeInteger(p) || !Number.isSafeInteger(n) || p < 0 || n < 0 || p > memory.length || n > memory.length-p)
    throw new Error(name + ' buffer is outside execution memory');
  return memory.subarray(p, p+n);
}

export function platformImports(write) {
  return {
    abort,
    platform_read(context, stream, pointer, length) {
      if (stream !== 0) return -1n;
      const destination = guestBuffer('platform_read', context, pointer, length);
      if (!context.stdin) return 0n;
      const count = context.stdin(destination);
      if (!Number.isSafeInteger(count) || count < -1 || count > destination.length)
        throw new Error('stdin reader returned an invalid byte count');
      return BigInt(count);
    },
    platform_write(context, stream, pointer, length) {
      if (stream !== 1 && stream !== 2) return -1n;
      const bytes = guestBuffer('platform_write', context, pointer, length);
      const accepted = write(stream, bytes, context);
      return BigInt(accepted === undefined ? length : accepted);
    },
  };
}
