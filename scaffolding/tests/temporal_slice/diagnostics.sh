#!/usr/bin/env bash
# Exercise a changed string through the same compiler as the numeric sweep.
set -euo pipefail
t=$(realpath "$(dirname "$0")")
p=$(realpath "${1:?private build}")
n=$(realpath "${2:?native build}")
d=$(realpath -ms "${3:?new comparison directory}")
if [[ $# -ge 4 ]]; then worker=$(realpath "$4"); fi
mkdir "$d"
cd "$d"
unset SLICE_EMIT SLICE_ENTRY SLICE_MODULES SLICE_SWEEP SLICE_NATIVE SLICE_INSPECT
unset SLICE_PATHS SLICE_TRAIN SLICE_ONLINE SLICE_COVERAGE SLICE_REBIND SLICE_WORKER SLICE_PROGRAM_OBJECT SLICE_LIBRARY BATCH_SLICE
export SLICE_PAGE_FILTER=1 SLICE_EARLY_EXIT=1 SLICE_SKIP_PREFIX=1 SLICE_RESTART=1
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1 SLICE_GROUPS=1
export SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 SLICE_SEARCH=1 SLICE_ARRAY_READS=1
export SLICE_PROBE_GROUPS=1 SLICE_COMMUTE=1 SLICE_LIVE_ARMS=1
cp "$t/diagnostic_guest.tower" initial.tower
sed 's/diagnostic 55296/diagnostic 20017/' initial.tower > changed.tower
for file in initial changed; do
    "$n/towerc" "$file.tower" --jobs 1 --emit foundation -o "$file.cold"
done
unset SLICE_NULL_EXITS
rc=0
"$p/session" initial.tower fixed.foundation changed.tower changed.cold > fixed.log || rc=$?
test "$rc" = 1
grep -F 'proposals=1 accepted=0 cancelled=0 refused=1' fixed.log
cmp initial.cold fixed.foundation
export SLICE_NULL_EXITS=1
BATCH_SLICE=1 SLICE_REQUIRE_VISIT=1 "$p/session" initial.tower repaired.foundation \
    {initial,changed,changed,initial}.{tower,cold} > replay.log
grep -F 'proposals=7 accepted=6 cancelled=1 refused=0 noops=4 changed=3' replay.log
cmp initial.cold repaired.foundation
sweep_status=0
bash "$t/sweep.sh" --legacy "$p" "$n/towerc" sweep decimal 2048 initial.tower 55296 20000 || sweep_status=$?
if (( sweep_status != 0 && sweep_status != 3 )); then exit "$sweep_status"; fi
cmp sweep/out/0000018.tower changed.tower
cmp sweep/out/0000018.repaired changed.cold

# Optional paired worker from ordinary.sh. Measure only the supported subset,
# including proposals that were cancelled during the coverage sweep.
if [[ $# -lt 4 ]]; then exit "$sweep_status"; fi
export SLICE_WORKER="$worker" SLICE_NATIVE="$n/towerc" SLICE_PROGRAM_OBJECT=1
export SLICE_PATHS=1 SLICE_TRAIN=1 SLICE_ONLINE=1 SLICE_LEARN_DIR="$d"
export SLICE_SPLICE=1 SLICE_FILTER=1 SLICE_RECENT_LENGTH=1
set -- sweep/out/*.tower
export tc="$n/towerc"
printf '%s\0' initial.tower "$@" | xargs -0 -P "${TOWER_BUILD_JOBS:-4}" -n1 bash -ec '
    "$tc" "$1" --jobs 1 --emit object -o "${1%.tower}.cold.o"
' --
args=(initial.tower initial.cold)
for file in "$@"; do args+=("$file" "${file%.tower}.cold"); done
/usr/bin/time -v -o paired.time "$p/session" "${args[@]}" > paired.log
grep "^accepted=$# cancelled=0 refused=0 switched=0 " paired.log
grep '^full_builds=0 ' paired.log
grep '^recordings=0 .* histories=1 unresolved=0 ' paired.log
grep '^source_ns=' paired.log
cmp accepted.o "${file%.tower}.cold.o"
exit "$sweep_status"
