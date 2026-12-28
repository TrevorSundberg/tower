// Node host for bridge_checks.tower: instantiate it with the bridge, run its
// checks (which also start a worker_threads worker) and check for leaks.
import {readFile} from 'node:fs/promises';
import {instantiate} from '../../library/js/bridge.mjs';

const bridge = await instantiate(await readFile(process.argv[2]));
const worker = new URL('../../library/js/worker.mjs', import.meta.url).href;
const result = await bridge.call('bridge_checks', {worker, node: true});
const live = bridge.call('bridge_live');
if (live !== 0 || bridge.live !== 0) throw new Error(`Bridge checks left ${live} live handles`);
console.log(`${result} in Node ${process.versions.node}`);
