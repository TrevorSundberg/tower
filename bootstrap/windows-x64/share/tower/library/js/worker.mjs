// Generic worker start-up for Tower modules, for browser workers and Node
// worker_threads. The first message must carry `module` (a WebAssembly.Module)
// and `entry` (the name of a Tower export). The worker instantiates the module
// with the bridge and calls `entry` with the first message and with every
// later one, in order. Messages that arrive while it starts wait in a queue.
import {instantiate} from './bridge.mjs';

const node = globalThis.process;
const threads = node && node.getBuiltinModule ? node.getBuiltinModule('node:worker_threads') : undefined;
const port = threads ? threads.parentPort : undefined;
let deliver, starting = false;
const queue = [];

async function start(message) {
  const bridge = await instantiate(message.module);
  deliver = data => bridge.call(message.entry, data);
  for (const data of queue.splice(0)) deliver(data);
}

function receive(data) {
  if (deliver) return deliver(data);
  queue.push(data);
  if (!starting) {
    starting = true;
    start(data).catch(error => { setTimeout(() => { throw error; }); });
  }
}

if (port) port.on('message', receive);
else globalThis.onmessage = event => receive(event.data);
