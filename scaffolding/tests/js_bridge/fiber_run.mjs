// Node host for fiber_checks.tower (library/js_async.tower): instantiate it
// with the fiber bridge, run the checks and check for leaks. With JavaScript
// Promise Integration the module given runs as it is; its asyncify variant
// (the same name with .asyncify.wasm, which the Makefile makes with Binaryen's
// wasm-opt) runs wherever it exists, also on engines without JavaScript
// Promise Integration, such as Node 20 and 22. With neither, the checks are
// reported as skipped.
import {access, readFile} from 'node:fs/promises';
import {instantiate} from '../../library/js/fibers.mjs';

async function check(file, how) {
  const bridge = await instantiate(await readFile(file));
  const summary = await bridge.call('fiber_checks');
  const live = bridge.call('fiber_live');
  if (live !== 0 || bridge.live !== 0) throw new Error(`Fiber checks (${how}) left ${live} live handles`);
  console.log(`fiber checks passed in Node ${process.versions.node} with ${how} (${summary.ticks} timer entries ran while fibers waited)`);
}

const file = process.argv[2];
const asyncified = file.replace(/\.wasm$/, '.asyncify.wasm');
const jspi = typeof WebAssembly.Suspending === 'function' && typeof WebAssembly.promising === 'function';
const hasAsyncify = await access(asyncified).then(() => true, () => false);
if (jspi) await check(file, 'JavaScript Promise Integration');
if (hasAsyncify) await check(asyncified, 'asyncify');
if (!jspi && !hasAsyncify) {
  console.log(`fiber checks skipped: Node ${process.versions.node} has no JavaScript Promise Integration, and there is ` +
    `no ${asyncified} (make it with WASM_OPT=<Binaryen's wasm-opt>)`);
}
