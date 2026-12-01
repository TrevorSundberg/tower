#!/usr/bin/env bash
set -euo pipefail
export PLAYWRIGHT_BROWSERS_PATH="$PWD/browser/bin" LD_LIBRARY_PATH="$PWD/libs/usr/lib/x86_64-linux-gnu"
run() { flock /tmp/tower-host-timing.lock flock /tmp/tower-host2-timing.lock taskset -c 0-3 node "$@"; }
records=evidence
for tag in paramtrace4 paramtrace1 bindingtrace paramcold4 basetrace1 basetrace4; do
    if test -e "$records/$tag.jsonl"; then echo "Existing observations in $records/$tag.jsonl" >&2; exit 1; fi
done
run evidence/replay/parameter-minimal.mjs >"$records/minimal.jsonl"
run evidence/replay/locations.mjs >"$records/locations.jsonl"
node evidence/replay/fields/serve.mjs &
server=$!
node evidence/replay/fields/baseline-server.mjs &
baseline=$!
close() { kill "$server" "$baseline"; wait "$server" || test "$?" -eq 143; wait "$baseline" || test "$?" -eq 143; }
trap close EXIT
browser() { run "evidence/replay/fields/$1.mjs" "${@:2}" >"$records/$4.log" 2>&1; }
browser run single 4 paramtrace4 full converge prime commentB shifted restore converge prime same cancel recover invalid repair
browser run single 1 paramtrace1 full:4 converge:4 prime commentB shifted
browser baseline-run single 1 basetrace1 full:4 converge:4 prime commentB shifted
browser run single 4 bindingtrace full converge prime binding
browser baseline-run single 4 basetrace4 full:4 converge:4 prime commentB shifted
browser run cold 4 paramcold4 full commentB shifted restore binding
