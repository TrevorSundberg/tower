#!/usr/bin/env bash
# Select recordings on a disjoint prefix. Keep the guest and the test
# sequence identical between the fixed and refusal-driven strategies.
set -euo pipefail
p=$(realpath "${1:?private build}")
tc=$(realpath "${2:?ordinary towerc}")
d=$(realpath "${3:?decimal corpus from operands.sh}")
out=$(realpath -ms "${4:?new output directory}")
mkdir "$out" "$out/learn"
export LC_ALL=C tc SLICE_PATHS=16 SLICE_COVERAGE=1 SLICE_AUDIT=1
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_RESTART=1 SLICE_PROBES=1 SLICE_PREFIXES=1
export SLICE_GROUPS=1 SLICE_BATCH_WRITES=1
unset SLICE_TRAIN SLICE_LEARN_DIR BATCH_SLICE SLICE_LIVE_ARMS SLICE_EMIT SLICE_REBIND SLICE_SCALAR SLICE_FILTER SLICE_FILTER_AUDIT SLICE_ONLINE SLICE_RECYCLE
if [[ $# == 5 ]]; then
    fresh=$(realpath "$5")
else
    fresh=$out/fresh
    mkdir "$fresh"
    "$p/generate" "$fresh" held-out decimal
    printf '%s\0' "$fresh"/*.tower | xargs -0 -P "${TOWER_BUILD_JOBS:-4}" -n1 bash -c '
        set -eu
        "$tc" "$1" --jobs 1 --emit foundation -o "${1%.tower}.cold"
    ' --
fi
test "$(sha256sum "$d"/00{00..63}.tower "$fresh"/*.tower | cut -d' ' -f1 | sort -u | wc -l)" = 2112
fixed=()
learn=()
cases=()
for i in {0000..0015}; do fixed+=("$d/$i.tower" "$out/$i.out"); done
for i in {0000..0063}; do learn+=("$d/$i.tower" "$d/$i.cold"); done
for i in {0321..2368}; do cases+=("$fresh/$i.tower" "$fresh/$i.cold"); done
run_policy() {
    local name=$1 rc=0
    shift
    "$p/session" "$@" "${cases[@]}" > "$out/$name.log" || rc=$?
    if [[ $rc != 3 && $rc != 0 ]]; then tail -12 "$out/$name.log"; return 1; fi
    grep -E '^(paths|accepted)=' "$out/$name.log"
    sed -n '/^paths=/,$p' "$out/$name.log" | grep '^path=' > "$out/$name.results"
    test "$(wc -l < "$out/$name.results")" = 2048
    grep -n '^path=[0-9]' "$out/$name.results" | cut -d: -f1 | sort > "$out/$name.ids"
}
run_policy fixed "${fixed[@]}"
for i in {0000..0015}; do cmp "$out/$i.out" "$d/$i.cold"; done
SLICE_TRAIN=64 SLICE_LEARN_DIR="$out/learn" run_policy learned "${learn[@]}"
comm -13 "$out/fixed.ids" "$out/learned.ids" > "$out/gained"
comm -23 "$out/fixed.ids" "$out/learned.ids" > "$out/lost"
wc -l "$out/gained" "$out/lost"
test -s "$out/gained"

# Compare the same learned histories with and without early rejection.
# The audit also attempts every predicted failure through ordinary replay.
check_filters() {
    local name=$1 samples=$2 limit=$3 control=$4 mode
    for mode in "${name}_audit" "$name"; do
        mkdir "$out/$mode"
        (
            export SLICE_PATHS=$limit SLICE_FILTER=1 SLICE_TRAIN=$samples SLICE_LEARN_DIR="$out/$mode"
            if [[ $mode == "${name}_audit" ]]; then export SLICE_FILTER_AUDIT=1; fi
            run_policy "$mode" "${learn[@]}"
        )
        grep -E '^checks=[0-9]+ rejected=[1-9]' "$out/$mode.log"
        if [[ $mode == "$control" ]]; then continue; fi
        cmp <(grep '^capture=' "$out/$control.log") <(grep '^capture=' "$out/$mode.log")
        cmp <(sed -E 's/ ops=[0-9]+//;s/ ns=.*$//' "$out/$control.results") \
            <(sed -E 's/ ops=[0-9]+//;s/ ns=.*$//' "$out/$mode.results")
    done
    cmp <(grep '^checks=' "$out/${name}_audit.log") <(grep '^checks=' "$out/$name.log")
}
check_filters filtered 64 16 learned

# Allow more histories without using any evaluation input for training.
if [[ ${SLICE_EXTENDED:-0} == 1 ]]; then
    test "$(sha256sum "$d"/{0000..0320}.tower "$fresh"/*.tower | cut -d' ' -f1 | sort -u | wc -l)" = 2369
    for i in {0064..0320}; do learn+=("$d/$i.tower" "$d/$i.cold"); done
    check_filters extended 321 64 extended_audit
    test "$(wc -l < "$out/extended.ids")" -ge 2046
    comm -23 "$out/learned.ids" "$out/extended.ids" > "$out/extended.lost"
    test ! -s "$out/extended.lost"
fi
