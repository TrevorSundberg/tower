#!/usr/bin/env bash
# From the prepared trial directory. The two ports are the inherited loopback fixtures.
set -euo pipefail
export PLAYWRIGHT_BROWSERS_PATH="$PWD/browser/bin"
export LD_LIBRARY_PATH="$PWD/libs/usr/lib/x86_64-linux-gnu"
fields=evidence/replay/fields
sed 's@gen/baseline/llvm.wasm@gen/parameter/llvm.wasm@' "$fields/baseline-server.mjs" >"$fields/parameter-server.mjs"
node "$fields/serve.mjs" >evidence/local-server.log 2>&1 &
candidate=$!
node "$fields/parameter-server.mjs" >evidence/parameter-server.log 2>&1 &
baseline=$!
close() {
    for pid in "$candidate" "$baseline"; do
        if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi
        wait "$pid" || test "$?" -eq 143
    done
}
trap close EXIT
run() { flock /tmp/tower-host-timing.lock flock /tmp/tower-host2-timing.lock taskset -c 0-3 node "$@"; }
browser() {
    local client=$1 mode=$2 width=$3 tag=$4
    shift 4
    test ! -e "evidence/$tag.jsonl"
    run "$fields/$client.mjs" "$mode" "$width" "$tag" "$@" >"evidence/$tag.log" 2>&1
}
for arm in checked parameter; do
    port=4973
    if [[ $arm == parameter ]]; then port=4974; fi
    curl -fsS --retry 5 --retry-connrefused "http://127.0.0.1:$port/trace.wasm" | cmp - "gen/$arm/llvm.wasm"
done
kill -0 "$candidate" "$baseline"
browser run single 4 localtrace4 full converge prime commentB shifted
browser baseline-run single 4 parametertrace4 full converge prime commentB shifted
browser baseline-run single 1 parametertrace1 full:4 converge:4 prime commentB shifted
browser run single 1 localtrace1 full:4 converge:4 prime commentB shifted
run evidence/replay/locations.mjs >evidence/local-locations.jsonl
browser run cold 4 localcold4 full prime commentB shifted
browser run cold 1 localcold1 full:4 prime commentB shifted
