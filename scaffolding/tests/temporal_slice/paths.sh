#!/usr/bin/env bash
# Hold the first five sources apart from the proposals in both runs.
set -euo pipefail
p=$(realpath "${1:?private build}")
d=$(realpath "${2:?decimal corpus from operands.sh}")
out=$(realpath -ms "${3:?new comparison directory}")
mkdir "$out"
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_RESTART=1 SLICE_PROBES=1 SLICE_PREFIXES=1
export SLICE_GROUPS=1 SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 SLICE_COVERAGE=1
unset BATCH_SLICE SLICE_LIVE_ARMS SLICE_EMIT SLICE_REBIND SLICE_SCALAR SLICE_ONLINE SLICE_RECYCLE
sources=()
for i in {0005..0320}; do sources+=("$d/$i.tower" "$d/$i.cold"); done
compare_paths() {
    local count=$1 name=$2 rc=0 i id
    local -a records=()
    for ((i=0; i<count; i++)); do
        printf -v id "%04d" "$i"
        records+=("$d/$id.tower" "$out/$name-$i.out")
    done
    SLICE_PATHS=$count "$p/session" "${records[@]}" "${sources[@]}" > "$out/$name.log" || rc=$?
    if [[ $rc != 3 ]]; then tail -10 "$out/$name.log"; return 1; fi
    for ((i=0; i<count; i++)); do
        printf -v id "%04d" "$i"
        cmp "$d/$id.cold" "$out/$name-$i.out"
    done
    grep -E '^(paths|accepted)=' "$out/$name.log"
}
compare_paths 1 one
compare_paths 5 five
BATCH_SLICE=1 compare_paths 5 batch
grep -qF 'accepted=13 cancelled=0 refused=303 switched=0 ' "$out/one.log"
grep -qF 'accepted=64 cancelled=0 refused=252 switched=46 ' "$out/five.log"
grep -qF 'accepted=138 cancelled=2 refused=279 switched=76 ' "$out/batch.log"
# A mismatched reference must stop at the first successful path.
rc=0
SLICE_PATHS=2 "$p/session" "$d/0000.tower" "$out/bad0" "$d/0001.tower" "$out/bad1" \
    "$d/0005.tower" "$d/0000.cold" > "$out/mismatch.log" || rc=$?
test "$rc" = 1
grep -qF 'Reference mismatch' "$out/mismatch.log"

if [[ ${4:-} == wide ]]; then
    sources=()
    for i in {0016..0320}; do sources+=("$d/$i.tower" "$d/$i.cold"); done
    compare_paths 1 single
    compare_paths 5 several
    compare_paths 16 wide
    grep -qF 'accepted=11 cancelled=0 refused=294 ' "$out/single.log"
    grep -qF 'accepted=61 cancelled=0 refused=244 ' "$out/several.log"
    grep -qF 'accepted=183 cancelled=0 refused=122 ' "$out/wide.log"
fi

# The second source is repairable and must not consume a recording.
# The third needs another path. A cancelled switch leaves the first active.
mkdir "$out/learn"
SLICE_PATHS=2 SLICE_TRAIN=3 SLICE_LEARN_DIR="$out/learn" BATCH_SLICE=1 \
    "$p/session" "$d/"{0000,0005,0001,0005,0025,0025,0000,0001,0005}.{tower,cold} > "$out/learn.log"
cmp "$out/learn/capture-00" "$d/0000.cold"
cmp "$out/learn/capture-01" "$d/0001.cold"
grep -qF 'capture=1 sample=2' "$out/learn.log"
grep -qF 'accepted=8 cancelled=1 refused=0 switched=4 ' "$out/learn.log"
grep -qF 'path=0 cancel=0 ops=0 writes=0 visible=0 ' "$out/learn.log"
