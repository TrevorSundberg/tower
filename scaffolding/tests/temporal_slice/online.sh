#!/usr/bin/env bash
# Record only on a committed miss. Never use the oracle to pick a path.
set -euo pipefail
p=$(realpath "${1:?private build}")
d=$(realpath "${2:?decimal corpus from operands.sh}")
out=$(realpath -ms "${3:?new output directory}")
mkdir "$out"
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_RESTART=1 SLICE_PROBES=1 SLICE_PREFIXES=1
export SLICE_GROUPS=1 SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 SLICE_COVERAGE=1
export SLICE_ONLINE=1 SLICE_TRAIN=1 SLICE_FILTER=1 SLICE_PATHS=64
unset BATCH_SLICE SLICE_LIVE_ARMS SLICE_EMIT SLICE_REBIND SLICE_SCALAR SLICE_FILTER_AUDIT SLICE_RECYCLE
run_session() {
    local name=$1 expected=$2 rc=0
    shift 2
    mkdir "$out/$name"
    SLICE_LEARN_DIR="$out/$name" "$p/session" "$@" > "$out/$name.log" || rc=$?
    if [[ $rc != "$expected" ]]; then tail -15 "$out/$name.log"; return 1; fi
}
# The cancelled miss must leave the prior revision ready for a zero-op repeat.
BATCH_SLICE=1 SLICE_FILTER_AUDIT=1 run_session cancel 0 "$d/"{0000,0005,0001,0001,0005,0025,0000}.{tower,cold}
cmp "$out/cancel/capture-01" "$d/0001.cold"
grep -q '^recorded=1 sample=2 ' "$out/cancel.log"
grep -q '^path=1 cancel=0 ops=0 writes=0 visible=0 ' "$out/cancel.log"
grep -q '^recordings=1 .*histories=2 unresolved=0 cancelled_misses=1$' "$out/cancel.log"
# A new recording at an undo boundary must still restore the anchor.
BATCH_SLICE=1 run_session undo 0 "$d/"{0000,0005,0005,0005,0001,0005}.{tower,cold}
grep -A2 "^recorded=1 sample=4 " "$out/undo.log" | tail -2 > "$out/undo.results"
head -1 "$out/undo.results" | grep -q "^path=0 cancel=0 ops=[0-9]* writes=0 visible=7 "
tail -1 "$out/undo.results" | grep -q "^path=0 cancel=0 ops=0 writes=0 visible=0 "
SLICE_PATHS=1 run_session capped 3 "$d/"{0000,0005,0001,0005}.{tower,cold}
grep -q '^recordings=0 .*histories=1 unresolved=1 ' "$out/capped.log"
test ! -e "$out/capped/capture-01"
run_session mismatch 1 "$d/"{0000.tower,0000.cold,0001.tower,0000.cold}
test -f "$out/mismatch/capture-01"
test "$(grep -c '^recorded=' "$out/mismatch.log" || true)" = 0

if [[ $# == 4 ]]; then
    fresh=$(realpath "$4")
    cases=()
    for i in {0321..2368}; do cases+=("$fresh/$i.tower" "$fresh/$i.cold"); done
    run_session stream 0 "$d/0000.tower" "$d/0000.cold" "${cases[@]}" "${cases[@]}"
    grep '^path=' "$out/stream.log" > "$out/stream.results"
    test "$(wc -l < "$out/stream.results")" = 4096
    tail -2048 "$out/stream.results" > "$out/warm.results"
    test "$(grep -c '^path=[0-9]' "$out/warm.results")" = 2048
    grep -E '^recordings=[1-9][0-9]* .* unresolved=0 ' "$out/stream.log"
    grep -E '^(accepted|checks)=' "$out/stream.log"
fi

# With an ordinary compiler, switch between source sizes and program
# shapes. Returning to a prior source must not capture it again.
if [[ -n ${SLICE_ORDINARY:-} ]]; then
    for form in body call many; do
        mkdir "$out/$form"
        "$p/generate" "$out/$form" operand "$form"
        for i in 0000 0001 0002; do
            "$SLICE_ORDINARY" "$out/$form/$i.tower" --jobs 1 --emit foundation -o "$out/$form/$i.cold"
        done
    done
    SLICE_FILTER_AUDIT=1 run_session mixed 0 "$d/0000."{tower,cold} \
        "$out/"{body,call,many}/{0000,0001,0002}.{tower,cold} \
        "$out/"{call,many,body}/{0001,0000,0002}.{tower,cold} "$d/0000."{tower,cold}
    grep '^path=' "$out/mixed.log" > "$out/mixed.results"
    test "$(wc -l < "$out/mixed.results")" = 19
    test "$(tail -10 "$out/mixed.results" | grep -c '^path=[0-9]')" = 10
    tail -1 "$out/mixed.results" | grep -q '^path=0 cancel=0 ops=0 writes=0 visible=[1-9]'
fi

if [[ -n ${SLICE_ORDINARY:-} ]]; then
    # Exercise replacements with an active undo anchor, cancellation
    # and a repeat of the last replacement after each shape change.
    shapes=()
    for i in 0000 0001 0002; do
        for dir in "$out/body" "$out/call" "$out/many" "$d"; do
            shapes+=("$dir/$i".{tower,cold} "$dir/$i".{tower,cold})
        done
    done
    SLICE_RECYCLE=1 SLICE_PATHS=4 SLICE_FILTER_AUDIT=1 BATCH_SLICE=1 \
        run_session recycle 0 "${shapes[@]}"
    grep -q '^recordings=[4-9]\|^recordings=[1-9][0-9]' "$out/recycle.log"
    grep -q ' histories=4 unresolved=0 ' "$out/recycle.log"
    grep -q "^path=[0-9] cancel=0 ops=0 writes=0 visible=0 " "$out/recycle.log"
    test "$(find "$out/recycle" -name 'capture-*' | wc -l)" = 4
    "$p/retention" "$out/recycle.log"
fi
