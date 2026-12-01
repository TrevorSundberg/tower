#!/usr/bin/env bash
set -euo pipefail
mkdir -p mutant-source/backend
cp checked-source/backend/{source_session,lowering,execution_functions}.tower mutant-source/backend/
# Keep the checked initializer, store and parameter validation. Deliberately
# force the old local slot into the load, even after local_reject.
sed -i 's/if valid { selected = edge.old_slot; }/selected = edge.old_slot;/;s/receipt_require(rebound == value.binding \&\& b.locals.data\[sem_get(rebound).index\] == edge.allocation);/\/\/ Intentional local-slot fault./' mutant-source/backend/source_session.tower
rg -Fq '// Intentional local-slot fault.' mutant-source/backend/source_session.tower
sed "s@'checked-source/'@'mutant-source/'@;s@'gen/checked'@'gen/mutant'@;s@await readFile('gen/stock/'+obj)@await readFile((['compiler-parser-nodes.o','compiler-semantics.o'].includes(obj)?'gen/checked/':'gen/stock/')+obj)@" evidence/replay/prepare-checked.mjs >evidence/replay/prepare-local-mutant.mjs
run() { flock /tmp/tower-host-timing.lock flock /tmp/tower-host2-timing.lock taskset -c 0-3 node "$@"; }
run evidence/replay/prepare-local-mutant.mjs trace backend-wasm.o >evidence/local-mutant.build 2>&1
if run evidence/replay/local-minimal.mjs mutant >evidence/local-mutant.jsonl 2>evidence/local-mutant.err; then
    echo 'Forced stale-slot reader matched fresh results' >&2
    exit 1
else
    status=$?
    echo "$status" >evidence/local-mutant.exit
    test "$status" = 1
    rg -q 'AssertionError.*slot' evidence/local-mutant.err
    jq -es 'length==4 and (.[-1] | .step=="slot" and .candidate.guest==[0,0] and .cold.guest==[0,11] and .candidate.object!=.cold.object and .candidate.ir!=.cold.ir)' evidence/local-mutant.jsonl >/dev/null
fi
