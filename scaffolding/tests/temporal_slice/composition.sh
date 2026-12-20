#!/usr/bin/env bash
# Generate all combinations before running the guest. A refusal fails the run.
set -euo pipefail
p=$(realpath "${1:?private build}")
tc=$(realpath "${2:?ordinary towerc}")
sweep=$(realpath "${3:?distinct numeric sweep directory}")
d=$(realpath -ms "${4:?new sample directory}")
export LC_ALL=C tc
mkdir "$d"
"$p/generate" "$d" compose "$sweep/src/0000.tower" "$sweep/out/"*.tower
cd "$d"
files=(*.tower)
test "${#files[@]}" = 1025
printf '%s\0' "${files[@]}" | xargs -0 -P "${TOWER_BUILD_JOBS:-4}" -n1 bash -c '
    set -eu
    "$tc" "$1" --jobs 1 --emit c --no-optimize -o "${1%.tower}.cold"
' --
args=()
for file in "${files[@]}"; do args+=("$file" "${file%.tower}.cold"); done
unset SINGLE_STEP TRACE_SLICE SLICE_INSPECT SLICE_SCALAR SLICE_SWEEP SLICE_COVERAGE SLICE_REBIND
export SLICE_EMIT=c SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1
export SLICE_GROUPS=1 SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 BATCH_SLICE=1
"$p/session" 0000.tower initial.c "${args[@]}" > replay.log || { tail -12 replay.log; exit 1; }
cmp initial.c 0000.cold
grep -F 'proposals=1359 accepted=1265 cancelled=94 refused=0 noops=95 changed=1264' replay.log
grep '^history=' replay.log
tail -3 replay.log
