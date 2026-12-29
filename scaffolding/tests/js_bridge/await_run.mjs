// Node host for await_checks.tower and mixed_checks.tower:
// node await_run.mjs await_checks.wasm mixed_checks.wasm
// The mixed checks need fibers: JavaScript Promise Integration, or the asyncify
// variant of the module, as fiber_run.mjs does.
import {access, readFile} from 'node:fs/promises';
import {awaitChecks, mixedChecks} from './await_host.mjs';

const [file, mixed] = process.argv.slice(2), node = `in Node ${process.versions.node}`;
console.log(`${await awaitChecks(await readFile(file), {exhaust: true})} ${node}`);
const asyncified = mixed.replace(/\.wasm$/, '.asyncify.wasm');
const jspi = typeof WebAssembly.Suspending === 'function' && typeof WebAssembly.promising === 'function';
const hasAsyncify = await access(asyncified).then(() => true, () => false);
if (jspi) console.log(`${await mixedChecks(await readFile(mixed))} ${node} with JavaScript Promise Integration`);
if (hasAsyncify) console.log(`${await mixedChecks(await readFile(asyncified))} ${node} with asyncify`);
if (!jspi && !hasAsyncify) console.log(`mixed fiber and await checks skipped ${node}: no JavaScript Promise Integration and no ${asyncified}`);
