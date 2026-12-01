#!/usr/bin/env bash
# From the prepared build directory. Keep the observed load and force the
# predecessor comparison at the LLVM predicate consumer in a disposable image.
set -euo pipefail
cp -rT checked-source mutant-source
file=mutant-source/backend/lowering.tower
old='observed_read(u32, probe_backend_owner(b), "compare.op", entity, &n.op) == ONe'
test "$(rg -Fc "$old" "$file")" = 1
sed -i 's/`match` = observed_read(u32, probe_backend_owner(b), "compare.op", entity, \&n.op) == ONe;/var current_op = observed_read(u32, probe_backend_owner(b), "compare.op", entity, \&n.op);\n    `match` = current_op == ONe || current_op == OEq;/' "$file"
rg -Fq 'current_op == ONe || current_op == OEq' "$file"
sed "s@'checked-source/'@'mutant-source/'@;s@'gen/checked'@'gen/mutant'@;s@await readFile('gen/stock/'+obj)@await readFile((['compiler-parser-nodes.o','compiler-semantics.o'].includes(obj)?'gen/checked/':'gen/stock/')+obj)@" \
    evidence/replay/prepare-checked.mjs >evidence/replay/prepare-mutant.mjs
run() { flock /tmp/tower-host-timing.lock taskset -c 0-3 node "$@"; }
run evidence/replay/prepare-mutant.mjs trace backend-wasm.o >evidence/mutant.build 2>&1
if run evidence/replay/comparison.mjs mutant >evidence/mutant.jsonl 2>evidence/mutant.err; then
    echo 'Expected the stale comparison to fail the fresh oracle' >&2
    exit 1
else
    status=$?
    echo "$status" >evidence/mutant.exit
    test "$status" = 1
    rg -q 'AssertionError.*reverse' evidence/mutant.err
    jq -es 'length==5 and all(.[:-1][]; .candidate==.cold) and
      (.[-1] | .step=="reverse" and .candidate.guest==[0,11] and .cold.guest==[11,0] and
       .candidate.object!=.cold.object and .candidate.wasm!=.cold.wasm and .candidate.ir!=.cold.ir)' evidence/mutant.jsonl >/dev/null
fi
