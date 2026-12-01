#!/usr/bin/env bash
# Repeat the inherited browser retirement and repair controls on the local reader.
set -euo pipefail
f=evidence/replay/fields
test ! -e evidence/localrecoverytrace.jsonl
sed 's/4973/4975/g' "$f/serve.mjs" >"$f/recovery-serve.mjs"
sed 's/4973/4975/g' "$f/run.mjs" >"$f/recovery-run.mjs"
node "$f/recovery-serve.mjs" >evidence/recovery-server.log 2>&1 &
server=$!
close() { kill "$server"; wait "$server" || test "$?" -eq 143; }
trap close EXIT
export PLAYWRIGHT_BROWSERS_PATH="$PWD/browser/bin"
export LD_LIBRARY_PATH="$PWD/libs/usr/lib/x86_64-linux-gnu"
flock /tmp/tower-host-timing.lock flock /tmp/tower-host2-timing.lock taskset -c 0-3 node "$f/recovery-run.mjs" single 4 localrecoverytrace full converge prime same cancel recover invalid repair binding >evidence/localrecoverytrace.log 2>&1
