// Node host for fiber_checks.tower (library/js_async.tower): instantiate it
// with the fiber bridge, run the checks and check for leaks. Without
// JavaScript Promise Integration the checks are reported as skipped.
import {readFile} from 'node:fs/promises';
import {instantiate} from '../../library/js/fibers.mjs';

if (typeof WebAssembly.Suspending !== 'function' || typeof WebAssembly.promising !== 'function') {
  console.log(`fiber checks skipped: Node ${process.versions.node} has no JavaScript Promise Integration`);
} else {
  const bridge = await instantiate(await readFile(process.argv[2]));
  const summary = await bridge.call('fiber_checks');
  const live = bridge.call('fiber_live');
  if (live !== 0 || bridge.live !== 0) throw new Error(`Fiber checks left ${live} live handles`);
  console.log(`fiber checks passed in Node ${process.versions.node} (${summary.ticks} timer entries ran while fibers waited)`);
}
