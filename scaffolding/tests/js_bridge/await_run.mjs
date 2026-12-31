// Node host for await_checks.tower: node await_run.mjs await_checks.wasm
// The mixed checks need fibers, which need JavaScript Promise Integration. browsers.mjs runs them.
import {readFile} from 'node:fs/promises';
import {awaitChecks} from './await_host.mjs';

console.log(`${await awaitChecks(await readFile(process.argv[2]), {exhaust: true})} in Node ${process.versions.node}`);
