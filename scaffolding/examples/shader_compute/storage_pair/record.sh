#!/usr/bin/env bash
# Run Draw's complete oracle and save exactly the bytes presented to each GPU binding.
set -eu
oracle=$(realpath "${1:?usage: record.sh DRAW_ORACLE WASM NEW_DIR [edit]}")
wasm=$(realpath "${2:?}")
mkdir "${3:?}"
cd "$3"
echo "f2e5bb4e8a5e6fb455658b0252e03954915fca4d46650211c6f4ced805da8998  $oracle" | sha256sum -c
sed -e '/^import assert/a import {appendFileSync} from "node:fs";' \
    -e '/^  finalize_particle_commands/i\  for (const [first,last] of [[base, commands], [commands - guard, end]]) appendFileSync("input.bin", new Uint8Array(words.buffer, first*4, (last-first)*4)); for (const [first,last] of [[control, commands-guard], [commands, end-guard]]) appendFileSync("input.logical", new Uint8Array(words.buffer, first*4, (last-first)*4));' \
    -e '/^  assert.deepEqual(words.subarray/a\  for (const [first,last] of [[base, commands], [commands - guard, end]]) appendFileSync("expected.bin", new Uint8Array(words.buffer, first*4, (last-first)*4)); for (const [first,last] of [[control, commands-guard], [commands, end-guard]]) appendFileSync("expected.logical", new Uint8Array(words.buffer, first*4, (last-first)*4));' \
    "$oracle" >record.mjs
if [[ ${4:-} == edit ]]; then sed -i 's/expected.set(\[1024,/expected.set([1025,/' record.mjs; fi
node record.mjs "$wasm"
