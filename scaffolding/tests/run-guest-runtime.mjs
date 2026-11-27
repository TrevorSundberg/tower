// Run the same guest on both interpreter layouts, the native host and Wasm.
// Usage: node scaffolding/tests/run-guest-runtime.mjs COMPILER [SOURCE [EXPECTED]]
import {readFile, mkdir} from 'node:fs/promises';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {guestString} from '../../playground/tests/guest_text.mjs';
import {executeWasm} from '../../playground/src/llvm-host.mjs';

const root = fileURLToPath(new URL('../../', import.meta.url));
const compiler = process.argv[2];
if (!compiler) throw Error('Supply a native Tower compiler');
const out = new URL('../../build/shared-runtime/', import.meta.url);
await mkdir(out, {recursive:true});
const input = process.argv[3] ?? root + 'scaffolding/tests/guest_runtime.tower';
const expected = await readFile(process.argv[4] ?? new URL('guest_runtime.expected', import.meta.url));
const grammar = ['--bedrock', root + 'scaffolding/bedrock.tower', '--foundation', root + 'scaffolding/foundation.tower'];
const wasmTarget = ['--target', 'wasm32-unknown-unknown'];

// Compile the small assertion guest once with the caller's installed compiler.
const companion = fileURLToPath(new URL('run_guest_runtime_test.tower', import.meta.url));
const check = fileURLToPath(new URL('runtime-output-check.wasm', out));
execFileSync(compiler, [companion, ...grammar, ...wasmTarget, '-o', check]);
const assertion = {wasm:await readFile(check), signatures:{
  runtime_observation:['u8*','u8*','usize'], wasm_execution:[], wasm_truncated:[],
}};
async function checkOutput(target, actual, execution) {
  const fields = {actual, expected};
  if (execution) fields.status = Buffer.from(execution.status);
  const verdict = await executeWasm(assertion, undefined, {imports:{
    wasm_execution:() => execution !== undefined,
    wasm_truncated:() => execution.outputTruncated,
    runtime_observation(ctx, name, data, capacity) {
      const bytes = fields[guestString(ctx, name)];
      if (data && capacity >= bytes.length) ctx.memory().set(bytes, data);
      return bytes.length;
    },
  }});
  if (verdict.status !== 'done') throw Error(target + ': ' + JSON.stringify({
    verdict, execution, expected:expected.toString('utf8'), actual:actual.toString('utf8'),
  }));
}

for (const triple of ['wasm32-unknown-unknown', 'x86_64-pc-linux-gnu']) {
  const output = execFileSync(compiler, [input, ...grammar, '--target', triple, '--interpret']);
  await checkOutput(triple, output);
}
const native = fileURLToPath(new URL('native-tests', out));
execFileSync(compiler, [input, ...grammar, '-o', native]);
await checkOutput('native', execFileSync(native));
const wasm = fileURLToPath(new URL('tests.wasm', out));
execFileSync(compiler, [input, ...grammar, ...wasmTarget, '-o', wasm]);
const result = await executeWasm({wasm:await readFile(wasm),
  signatures:{platform_write:['u32','u8*','usize']}});
await checkOutput('Wasm', Buffer.from(result.output), result);
console.log('Tower runtime: 32/64-bit interpretation, native execution and Wasm execution passed.');
