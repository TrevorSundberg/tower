#!/usr/bin/env bash
# Linux x64. Compare ordinary source compilation with Temporal plus the same
# ordinary compiler's Foundation input. Do not count the control as replay.
set -euo pipefail
t=$(realpath "$(dirname "$0")")
p=$(realpath "${1:?private build}")
n=$(realpath "${2:?native build}")
d=$(realpath -ms "${3:?new output directory}")
export tc=$n/towerc
mkdir "$d"
cd "$d"
unset SLICE_NATIVE SLICE_EMIT SLICE_WORKER SLICE_TRAIN SLICE_PATHS SLICE_ONLINE
unset SLICE_SWEEP SLICE_ENTRY SLICE_MODULES SLICE_INSPECT SLICE_LLVM BATCH_SLICE
export SLICE_PAGE_FILTER=1 SLICE_EARLY_EXIT=1 SLICE_SKIP_PREFIX=1 SLICE_RESTART=1
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1 SLICE_GROUPS=1
export SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 SLICE_SEARCH=1 SLICE_ARRAY_READS=1
export SLICE_PROBE_GROUPS=1 SLICE_COMMUTE=1 SLICE_NULL_EXITS=1
cp "$t/../../compiler/utf8.tower" 0000000.tower
bash "$t/ordinary.sh" "$p" "$n" . worker worker
# Select a conditional sample explicitly. Keep the full sweep denominator.
sweep_status=0
bash "$t/sweep.sh" --legacy "$p" "$tc" sweep decimal 2048 0000000.tower 55296 20000 || sweep_status=$?
if (( sweep_status != 0 && sweep_status != 3 )); then exit "$sweep_status"; fi
supported=(sweep/out/*.tower)
test "${#supported[@]}" -ge 256
cp "${supported[@]:0:256}" .
mkdir mixed
cp 0000000.tower mixed/
for value in {20000..20063}; do
    sed "s/scalar >= 55296/scalar >= $value/g" 0000000.tower > "mixed/$value.tower"
done
printf '%s\0' *.tower mixed/*.tower | xargs -0 -P "${TOWER_BUILD_JOBS:-4}" -n1 bash -c '
    set -eu
    "$tc" "$1" --jobs 1 --emit foundation -o "${1%.tower}.foundation"
    "$tc" "$1" --jobs 1 --library --emit object -o "${1%.tower}.foundation.o"
' --
test "$(sha256sum ./*.foundation.o | cut -d' ' -f1 | sort -u | wc -l)" -eq 257
export SLICE_NATIVE=$tc SLICE_LIBRARY=1 SLICE_WORKER="$d/worker/guest.so"
export SLICE_PATHS=1 SLICE_TRAIN=1 SLICE_ONLINE=1 SLICE_SPLICE=1 SLICE_FILTER=1 SLICE_RECENT_LENGTH=1
compare_units() {
    local file
    local args=()
    for file in "$@"; do args+=("$file" "${file%.tower}.foundation"); done
    SLICE_LEARN_DIR="$PWD" /usr/bin/time -v -o run.time "$p/session" "${args[@]}" > run.log
    grep '^recordings=0 .* histories=1 unresolved=0 ' run.log
    grep -E '^(source_ns|full_builds|accepted)=' run.log
    cmp accepted.o "${file%.tower}.foundation.o"
}
compare_units *.tower
grep '^accepted=256 cancelled=0 refused=0 switched=0 ' run.log
grep '^native_builds=257 native_reused=0 ' run.log
cd mixed
# A full build followed by an undo leaves the retained history unchanged.
compare_units 0000000.tower 20000.tower 0000000.tower 2*.tower
grep '^full_builds=[1-9]' run.log
grep -m1 '^path=0 cancel=0 ops=0 writes=0 visible=0 ' run.log
grep '^native_builds=.* native_reused=0 ' run.log
# Give the guard miss the wrong object. The accepted initial unit must survive.
mkdir negative
cd negative
rc=0
SLICE_LEARN_DIR="$PWD" "$p/session" ../0000000.tower ../0000000.foundation \
    ../20000.tower ../0000000.foundation > mismatch.log || rc=$?
test "$rc" = 1
grep '^path=refused ' mismatch.log
cmp accepted.o ../0000000.foundation.o
exit "$sweep_status"
