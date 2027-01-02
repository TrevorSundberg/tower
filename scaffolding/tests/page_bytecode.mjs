// page_bytecode.mjs MODULE.wasm WORKERS PROGRAM.tower FILE.towerbc ...
// The compiler of the page in MODULE.wasm has to write the bytecode in FILE, which the one of this computer has written.
// WORKERS lists numbers, such as 1,8. The compiler starts once with each of them. It is 1 for a module without threads.
import {readFile} from 'node:fs/promises';
import {Worker} from 'node:worker_threads';
import {builtins, files, loadTowerBytes} from '../../playground/tests/compiler-fixtures.mjs';

const [module, workers, ...rest] = process.argv.slice(2), bytes = await readFile(module);
for (const capacity of workers.split(',').map(Number)) {
  let started = 0;
  const workerFactory = url => {
    const worker = new Worker(url), post = worker.postMessage.bind(worker);
    worker.postMessage = message => { if (message.id) started++; post(message); };
    return worker;
  };
  const tower = await loadTowerBytes(bytes, undefined, builtins.foundation, undefined, builtins.bedrock, {threads: {capacity, workerFactory}});
  for (let i = 0; i < rest.length; i += 2) {
    const entry = '.tower/' + rest[i], wanted = await readFile(rest[i + 1]);
    tower.configureModules({entry});
    const handle = tower.compile(files.find(file => file.path === entry).text, {pointerBytes: 4});
    const made = Buffer.from(tower.bytecode(handle));
    tower.destroyExecution(handle);
    const at = made.findIndex((byte, place) => byte !== wanted[place]);
    if (!made.equals(wanted)) throw new Error(`${rest[i]}, ${capacity} workers: ${made.length} bytes and not ${wanted.length}, the first other one is ${at < 0 ? made.length : at}`);
  }
  tower.close();
  if (capacity > 1 && started === 0) throw new Error(`None of the ${capacity} workers had anything to do`);
}
console.log(`${rest.length / 2} programs have the bytecode that the compiler of this computer writes. Workers: ${workers}`);
