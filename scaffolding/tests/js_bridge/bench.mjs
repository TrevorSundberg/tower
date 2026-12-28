// Times each bridge_bench.tower export: nanoseconds per operation, best of
// several runs. Usage: node bench.mjs bridge_bench.wasm [count] [name-filter]
import {readFile} from 'node:fs/promises';
import {instantiate} from '../../library/js/bridge.mjs';

const bridge = await instantiate(await readFile(process.argv[2]));
const count = Number(process.argv[3] ?? 1000000);
const filter = process.argv[4] ?? '';
const subject = {width: 1920, child: {}, text: '0123456789abcdef', f() { return 1; }};
function best(run) {
  let fastest = Infinity;
  for (let i = 0; i < 7; ++i) {
    const start = performance.now();
    run();
    fastest = Math.min(fastest, performance.now() - start);
  }
  return fastest * 1e6 / count;
}
function report(name, ns) {
  const heap = (process.memoryUsage().rss / 1048576).toFixed(0);
  console.log(`${name.padEnd(22)} ${ns.toFixed(1).padStart(7)} ns   (rss ${heap} MiB, live ${bridge.live})`);
}
const names = Object.keys(bridge.exports).filter(name => name.startsWith('bench_') && name !== 'bench_entry' && name.includes(filter));
for (const name of names) report(name, best(() => bridge.call(name, subject, count)));
if (!filter || 'entry'.includes(filter)) {
  report('bridge.call entry', best(() => { for (let i = 0; i < count; ++i) bridge.call('bench_entry', i & 1023); }));
  const raw = bridge.exports.bench_entry;
  report('raw export call', best(() => { for (let i = 0; i < count; ++i) raw(i); }));
}
console.log(`(${count} iterations, best of 7; Node ${process.versions.node})`);
