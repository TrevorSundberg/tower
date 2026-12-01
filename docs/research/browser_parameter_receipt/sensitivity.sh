#!/usr/bin/env bash
# Deliberately defective image for checking the real LLVM operand consumer.
set -euo pipefail
mkdir -p mutant-source/backend
cp checked-source/backend/{source_session,lowering,execution_functions}.tower mutant-source/backend
sed -i 's/if old != 0 { selected = old; }/selected = bits(ParameterShape*, prior.history.captures.data).slot + 1;/;s/receipt_require(rebound == value.binding);/\/\/ Intentional stale-slot fault in the sensitivity image./' mutant-source/backend/source_session.tower
sed "s/'checked-source\//'mutant-source\//;s/'gen\/checked'/'gen\/mutant'/;s@await readFile('gen/stock/'+obj)@await readFile((['compiler-parser-nodes.o','compiler-semantics.o'].includes(obj)?'gen/checked/':'gen/stock/')+obj)@" evidence/replay/prepare-checked.mjs >evidence/replay/prepare-mutant.mjs
sed "s/open('checked'/open('mutant'/" evidence/replay/parameter-minimal.mjs >evidence/replay/mutant-minimal.mjs
run() { flock /tmp/tower-host-timing.lock flock /tmp/tower-host2-timing.lock taskset -c 0-3 node "$@"; }
run evidence/replay/prepare-mutant.mjs trace backend-wasm.o
if run evidence/replay/mutant-minimal.mjs >evidence/mutant.jsonl 2>evidence/mutant.err; then
    echo 'Stale slot incorrectly passed comparison' >&2; exit 1
else
    status=$?
    test "$status" -eq 1
    rg -q 'AssertionError.*rebind' evidence/mutant.err
    jq -es '.[-1]|.step=="rebind" and .candidate.object!=.cold.object and .candidate.raw!=.cold.raw and .candidate.guards==.cold.guards' evidence/mutant.jsonl >/dev/null
fi
