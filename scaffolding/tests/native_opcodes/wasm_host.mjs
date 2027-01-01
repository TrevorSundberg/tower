// OS and C entry ABI for the cross-compiled Tower check executable.
import {readFileSync, writeSync} from 'node:fs';

const [file, ...args] = process.argv.slice(2);
const decoder = new TextDecoder();
const bytes = () => new Uint8Array(instance.exports.memory.buffer);
let clockMemory;
function string(address) {
  const memory = bytes();
  const end = memory.indexOf(0, address);
  if (end < address) throw Error('Unterminated Wasm string');
  return decoder.decode(memory.subarray(address, end));
}
const env = {
  monotonic_ns: process.hrtime.bigint,
  // Zero if nobody asked this program to count (tools/count_wasm.tower).
  executed_instructions: () => instance.exports.instructions?.value ?? 0n,
  abort() { throw Error('Wasm aborted'); },
  platform_write(stream, address, length) { return BigInt(writeSync(stream, bytes().subarray(address, address + length))); },
  puts(address) { console.log(string(address)); return 0; },
  printf(format, ...words) {
    let i = 0;
    const text = string(format).replaceAll('%lu', () => String(BigInt.asUintN(64, words[i++])));
    process.stdout.write(text);
    return text.length;
  },
  clock_gettime(id, address) {
    const buffer = instance.exports.memory.buffer;
    if (clockMemory?.buffer !== buffer) clockMemory = new DataView(buffer);
    let ns;
    if (id === 1) ns = process.hrtime.bigint();
    else {
      const cpu = process.cpuUsage();
      ns = BigInt(cpu.user + cpu.system) * 1000n;
    }
    clockMemory.setBigInt64(address, ns / 1000000000n, true);
    clockMemory.setBigInt64(address + 8, ns % 1000000000n, true);
    return 0;
  }
};
const module = await WebAssembly.compile(readFileSync(file));
const instance = await WebAssembly.instantiate(module, {env, tower: {
  trap(address, offset) { throw Error(string(address) + ' at ' + offset); }
}});
const argv = [file, ...args].map(arg => {
  const data = new TextEncoder().encode(arg + '\0');
  const address = instance.exports.malloc(data.length);
  if (!address) throw Error('Wasm argv allocation failed');
  bytes().set(data, address);
  return address;
});
const address = instance.exports.malloc(4 * (argv.length + 1));
if (!address) throw Error('Wasm argv vector allocation failed');
new Uint32Array(instance.exports.memory.buffer, address, argv.length + 1).set([...argv, 0]);
try {
  process.exitCode = instance.exports.main(argv.length, address);
} catch (error) {
  // The checker's memory survives a trap. Keep its pending diagnostics.
  try { instance.exports.flush_check_report?.(); }
  catch (failure) { console.error("Cannot flush the check report", failure); }
  throw error;
}
