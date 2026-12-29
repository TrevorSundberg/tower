// Browser host for bridge_checks.tower, fiber_checks.tower, await_checks.tower
// and mixed_checks.tower, served by browsers.mjs under a strict Content-Security-Policy. The result is left in
// globalThis.bridgeResult. Fiber checks run where the engine has JavaScript
// Promise Integration and are reported as skipped elsewhere.
import {instantiate} from '../../library/js/bridge.mjs';
import {instantiate as instantiateWithFibers} from '../../library/js/fibers.mjs';
import {awaitChecks, mixedChecks} from './await_host.mjs';

const violations = [];
document.addEventListener('securitypolicyviolation', event => {
  if (event.blockedURI !== 'eval') violations.push(event.violatedDirective + ' ' + event.blockedURI);
});

async function bytes(path) {
  const response = await fetch(path);
  if (!response.ok) throw new Error(`Cannot load ${path}: HTTP ${response.status}`);
  return response.arrayBuffer();
}

async function fibers() {
  if (typeof WebAssembly.Suspending !== 'function' || typeof WebAssembly.promising !== 'function')
    return 'fiber checks skipped (no JavaScript Promise Integration)';
  const bridge = await instantiateWithFibers(await bytes('/fiber_checks.wasm'));
  await bridge.call('fiber_checks');
  const live = bridge.call('fiber_live');
  if (live !== 0 || bridge.live !== 0) throw new Error(`Fiber checks left ${live} live handles`);
  return 'fiber checks passed; ' + await mixedChecks(await bytes('/mixed_checks.wasm'));
}

async function main() {
  let evaluated = true;
  try { (0, eval)('1'); } catch { evaluated = false; }
  if (evaluated) throw new Error('The page is not under a Content-Security-Policy that forbids eval');
  const bridge = await instantiate(await bytes('/bridge_checks.wasm'));
  const worker = new URL('../../library/js/worker.mjs', import.meta.url).href;
  const result = await bridge.call('bridge_checks', {worker, workerType: 'module', node: false});
  const live = bridge.call('bridge_live');
  if (live !== 0 || bridge.live !== 0) throw new Error(`Bridge checks left ${live} live handles`);
  const awaitResult = await awaitChecks(await bytes('/await_checks.wasm'));
  const fiberResult = await fibers();
  if (violations.length) throw new Error('Content-Security-Policy violations: ' + violations.join('; '));
  return [result, awaitResult, fiberResult].join('; ');
}

main().then(text => { globalThis.bridgeResult = {ok: true, text}; },
  error => { globalThis.bridgeResult = {ok: false, text: String(error && error.stack || error)}; });
