// Run the host/parser command with the browser's portable WASI host. The full
// suite needs the source fixtures as well as its grammar modules. Its CMake
// target maps __FILE__ to this mounted tree, independent of the build host.
// Usage: node scaffolding/tests/host-wasi.mjs program.wasm [arguments...]
// With TOWER_TEST_PHASES="first:8 then:1" it starts that many workers for each exported function,
// one function after the other, all with the same memory of 2 MiB. The image checks itself.
import {readFile, readdir} from 'node:fs/promises';
import {Worker, workerData} from 'node:worker_threads';
import {TowerWASI, WASIExit} from '../../playground/src/wasi-host.mjs';
if (workerData?.towerInstance) {
  const {module, memory, entry, ordinal} = workerData;
  (await WebAssembly.instantiate(module, {env: {memory}})).exports[entry](ordinal);
} else if (process.env.TOWER_TEST_PHASES) {
  const module = await WebAssembly.compile(await readFile(process.argv[2]));
  const memory = new WebAssembly.Memory({initial:32, maximum:32768, shared:true});
  let finished = 0;
  for (const phase of process.env.TOWER_TEST_PHASES.split(' ')) {
    const [entry, workers] = phase.split(':');
    await Promise.all(Array.from({length:Number(workers)}, (_, ordinal) => new Promise((resolve, reject) => {
      const worker = new Worker(new URL(import.meta.url), {workerData:{towerInstance:true, module, memory, entry, ordinal}});
      worker.once('error', reject);
      worker.once('exit', code => { code === 0 ? resolve(finished++) : reject(new Error(`Worker for ${entry} ended with ${code}`)); });
    })));
  }
  console.log(`Workers finished: ${finished}`);
} else {
const root = new URL('../', import.meta.url);
// A module, or every module in a folder: "tests/format_inputs/". The empty name is the whole tree.
async function sources(name) {
  if (name === '' || name.endsWith('/')) return (await Promise.all((await readdir(new URL(name, root), {withFileTypes:true}))
    .map(entry => sources(name + entry.name + (entry.isDirectory() ? '/' : ''))))).flat();
  return /\.tower$|^tests\/format_inputs\/[^/]+\.(expected|spans)$/.test(name) ? [{path:name, text:await readFile(new URL(name, root), 'utf8')}] : [];
}
const host = new TowerWASI({log: text => process.stdout.write(text + '\n')});
// The complete check lists what each program may use, so a change elsewhere doesn't repeat it.
const files = (await Promise.all((process.env.TOWER_TEST_SOURCES?.split(' ').filter(Boolean) ?? ['']).map(sources))).flat();
host.mountFiles([...files.map(file => ({...file, path:'source/' + file.path})), ...files]);
const argv = process.argv.slice(2).map(arg => new TextEncoder().encode(arg + '\0'));
const pointerBytes = 4;
host.wasiImport.args_sizes_get = (count, size) => {
  host.put32(count, argv.length); host.put32(size, argv.reduce((sum, arg) => sum + arg.length, 0)); return 0;
};
host.wasiImport.args_get = (pointers, buffer) => {
  for (const arg of argv) {
    host.put32(pointers, buffer); host.memory(buffer, arg.length).set(arg);
    pointers += pointerBytes; buffer += arg.length;
  }
  return 0;
};
const {instance} = await WebAssembly.instantiate(await readFile(process.argv[2]), {wasi_snapshot_preview1: host.wasiImport});
host.initialize(instance);
try { instance.exports._start(); }
catch (error) { if (error instanceof WASIExit) process.exitCode = error.code; else throw error; }
}
