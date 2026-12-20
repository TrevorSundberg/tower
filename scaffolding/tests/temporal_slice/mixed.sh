#!/usr/bin/env bash
# Alternate program shapes in a single serial compiler session.
set -euo pipefail
p=$(realpath "${1:?private build}")
root=$(realpath "${2:?corpus from operands.sh}")
out=$(realpath -ms "${3:?new results directory}")
mkdir "$out"
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_RESTART=1 SLICE_PROBES=1 SLICE_PREFIXES=1
export SLICE_GROUPS=1 SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 SLICE_COVERAGE=1
export SLICE_ONLINE=1 SLICE_RECYCLE=1 SLICE_TRAIN=1 SLICE_FILTER=1 SLICE_FILTER_AUDIT=1 SLICE_PATHS="${SLICE_MIXED_PATHS:-64}"
unset BATCH_SLICE SLICE_LIVE_ARMS SLICE_EMIT SLICE_REBIND SLICE_SCALAR
args=()
for i in {0000..0320}; do
    args+=("$root/"{body,call,many,decimal}/"$i".{tower,cold})
done
SLICE_LEARN_DIR="$out" /usr/bin/time -v -o "$out/time" "$p/session" "${args[@]}" > "$out/log"
test "$(grep -c '^path=' "$out/log")" = 1283
test "$(grep -c '^path=refused' "$out/log")" = "$(grep -c '^recorded=' "$out/log")"
grep -E "^recordings=.* histories=$SLICE_PATHS unresolved=0 " "$out/log"
grep -E '^(accepted|checks)=' "$out/log"
"$p/retention" "$out/log"
