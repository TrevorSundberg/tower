// Node host for fiber_checks.tower (library/js_async.tower): instantiate it with the fiber bridge,
// run the checks and check for leaks. It takes the module on a Node with JavaScript Promise
// Integration (Node 25 or newer, or Node 24 with --experimental-wasm-jspi), or on any Node its
// asyncify variant, which the Makefile makes with Binaryen's wasm-opt.
import {readFile} from 'node:fs/promises';
import {instantiate} from '../../library/js/fibers.mjs';

const bridge = await instantiate(await readFile(process.argv[2]));
const summary = await bridge.call('fiber_checks');
const live = bridge.call('fiber_live');
if (live !== 0 || bridge.live !== 0) throw new Error(`Fiber checks left ${live} live handles`);
console.log(`fiber checks passed in Node ${process.versions.node} (${summary.ticks} timer entries ran while fibers waited)`);
