// Generic worker start-up for Tower modules, for browser workers and Node
// worker_threads. The first message must carry `module` (a WebAssembly.Module)
// and `entry` (the name of a Tower export). The worker instantiates the module
// with the bridge and calls `entry` with the first message and with every
// later one, in order. Messages that arrive while it starts wait in a queue.
import {createBridge, instantiate} from './bridge.mjs';

const node = globalThis.process;
const threads = node && node.getBuiltinModule ? node.getBuiltinModule('node:worker_threads') : undefined;
const port = threads ? threads.parentPort : undefined;
let deliver, starting = false;
const queue = [];

// Optional settings for Wasm libraries. Configure before the first message.
// An import-free core reserves the last N table slots for a connector
// module's N exported bridge functions. A different module can instead
// request a memory by storing its initial page count in a custom section.
let settings;
function configureWorker(options) {
  if (starting) throw new Error('The worker has already started');
  settings = options;
}

async function connect(module, connector) {
  const instance = await WebAssembly.instantiate(module, {});
  const bridge = createBridge();
  const calls = new WebAssembly.Instance(new WebAssembly.Module(connector), bridge.imports()).exports;
  const table = instance.exports.__indirect_function_table;
  const count = Object.keys(calls).length;
  for (let i = 0; i < count; i++) table.set(table.length - count + i, calls[i]);
  bridge.attach(instance, module);
  bridge.start();
  return bridge;
}

async function start(message) {
  const {module, entry} = message;
  const {connectorSection, memorySection, configure, passExports} = settings || {};
  const connector = connectorSection && WebAssembly.Module.customSections(module, connectorSection)[0];
  const pages = memorySection && WebAssembly.Module.customSections(module, memorySection)[0];
  const bridge = connector ? await connect(module, connector) : await instantiate(module, pages &&
    {imports: {env: {memory: new WebAssembly.Memory({initial: new DataView(pages).getUint32(0, true)})}}});
  if (configure) configure(bridge);
  deliver = passExports ? data => bridge.call(entry, data, bridge.exports) : data => bridge.call(entry, data);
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

export {configureWorker};
