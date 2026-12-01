#!/usr/bin/env bash
# From the prepared build. The complete process includes a cold oracle per edit.
set -euo pipefail
out=${1:-records}
test -s "$out/retained.jsonl"
timing='data:text/javascript,const t=performance.now(),c=process.cpuUsage();process.on("exit",()=>console.error(JSON.stringify({wallMs:performance.now()-t,cpuUs:process.cpuUsage(c),peakKiB:process.resourceUsage().maxRSS})))'
run() {
    local tag=$1 arm=$2
    shift 2
    flock /tmp/tower-host-timing.lock taskset -c 0-3 node "$@" --import "$timing" \
        evidence/replay/scope.mjs "$arm" >"$out/$tag.jsonl" 2>"$out/$tag.time"
}
run stock stock
run world-a world
run lookup-a scope
run lookup-b scope
run world-b world
run bounds scope --wasm-enforce-bounds-checks
if run stale stale; then
    echo "Stale outer binding unexpectedly passed the shadow edit" >&2
    exit 1
else
    status=$?
    echo "$status" >"$out/stale.exit"
    test "$status" = 1
    rg -q 'AssertionError.*shadow' "$out/stale.time"
    jq -se 'map(.step)==["prime","comment","padded","shadow"] and all(.[:-1][];.candidate==.cold) and
        (last | .candidate.guest==[0,11] and .cold.guest==[0,0] and .candidate.ir!=.cold.ir and
        .candidate.object!=.cold.object and .candidate.wasm!=.cold.wasm)' "$out/stale.jsonl" >/dev/null
fi
products='[.step,.source,.caller,.candidate,.cold]'
for tag in world-a lookup-a lookup-b world-b bounds; do
    diff -u <(jq -c "$products" "$out/stock.jsonl") <(jq -c "$products" "$out/$tag.jsonl")
    jq -se 'length==13 and all(.[];.trace[-1]=="trial.world_disposed")' "$out/$tag.jsonl" >/dev/null
done
jq -c "$products" "$out/retained.jsonl" >"$out/retained-products.jsonl"
jq -c "select(.step!=\"padded\" and .step!=\"shadow\" and .step!=\"remove\") | $products" \
    "$out/lookup-a.jsonl" >"$out/current-products.jsonl"
cmp "$out/retained-products.jsonl" "$out/current-products.jsonl"
