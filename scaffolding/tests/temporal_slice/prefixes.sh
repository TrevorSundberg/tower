#!/usr/bin/env bash
# Two edits that each work alone move the first mismatch in a byte loop.
set -euo pipefail
p=$(realpath "${1:?private build}")
tc=$(realpath "${2:?ordinary towerc}")
d=$(realpath -ms "${3:?new sample directory}")
mkdir "$d" "$d/src"
"$p/generate" "$d/src" number distinct
cd "$d"
cp src/0000.tower base.tower
sed 's/+ 73222222;/+ 23434776;/' base.tower > left.tower
sed 's/+ 83222222;/+ 29293327;/' base.tower > right.tower
sed 's/+ 83222222;/+ 29293327;/' left.tower > both.tower
sed -e 's/+ 73222222;/+ 37983635;/' -e 's/+ 83222222;/+ 37588987;/' base.tower > longer.tower
for file in *.tower; do
    "$tc" "$file" --jobs 1 --emit c --no-optimize -o "${file%.tower}.cold"
done
export SLICE_EMIT=c SLICE_AUDIT=1 SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1
export SLICE_GROUPS=1 SLICE_BATCH_WRITES=1
unset SLICE_PREFIXES SLICE_SWEEP SLICE_INSPECT SLICE_COVERAGE BATCH_SLICE
args=(base.tower initial.c {base,left,right,both,longer,base}.{tower,cold})
rc=0
"$p/session" "${args[@]}" > control.log || rc=$?
test "$rc" = 1
cmp initial.c base.cold
grep -F 'proposals=6 accepted=4 cancelled=0 refused=2 noops=1 changed=3' control.log
SLICE_PREFIXES=1 BATCH_SLICE=1 "$p/session" "${args[@]}" > replay.log
cmp initial.c base.cold
grep -F 'proposals=9 accepted=8 cancelled=1 refused=0 noops=2 changed=7' replay.log
