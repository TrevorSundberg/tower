// Node host for fiber_checks.tower (library/js_async.tower), for work on it by hand: instantiate it
// with the fiber bridge, run the checks and check for leaks. It takes the module on a Node with
// JavaScript Promise Integration (--experimental-wasm-jspi in Node 24), or on any Node its
// asyncify variant, which the Makefile makes with Binaryen's wasm-opt. browsers.mjs runs the
// module in every check.
import {readFile} from 'node:fs/promises';
import {instantiate} from '../../library/js/fibers.mjs';

const bridge = await instantiate(await readFile(process.argv[2]));
const summary = await bridge.call('fiber_checks');
const live = bridge.call('fiber_live');
if (live !== 0 || bridge.live !== 0) throw new Error(`Fiber checks left ${live} live handles`);
console.log(`fiber checks passed in Node ${process.versions.node} (${summary.ticks} timer entries ran while fibers waited)`);
