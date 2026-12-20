#!/usr/bin/env bash
# Run the instrumented Tower driver through native object emission.
set -euo pipefail
p=$(realpath "${1:?private build}")
export tc=$(realpath "${2:?ordinary towerc}")
d=$(realpath -ms "${3:?new object directory}")
mkdir "$d"
cd "$d"
"$p/generate" . native objects
printf '%s\0' {0000..0256} | xargs -0 -P "${TOWER_BUILD_JOBS:-4}" -n1 bash -c '
    "$tc" "$1.tower" --jobs 1 --emit object -o "$1.o"
' --
cmp 0000.o 0001.o
test "$(sha256sum ./*.o | cut -d' ' -f1 | sort -u | wc -l)" -eq 4
unset SLICE_NATIVE SLICE_LIBRARY SLICE_SWEEP SLICE_COVERAGE SLICE_INSPECT SLICE_LLVM
export SLICE_PAGE_FILTER=1 SLICE_EARLY_EXIT=1 SLICE_SKIP_PREFIX=1 SLICE_RESTART=1
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1 SLICE_GROUPS=1
export SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 BATCH_SLICE=1 SLICE_PATHS=4 SLICE_SPLICE=1
export SLICE_EMIT=object SLICE_SEARCH=1 SLICE_PROBE_GROUPS=1 SLICE_COMMUTE=1
export SLICE_NULL_EXITS=1 SLICE_ARRAY_READS=1 SLICE_FILTER=1 SLICE_RECENT_LENGTH=1
export SLICE_TRAIN=1 SLICE_ONLINE=1 SLICE_LEARN_DIR="$d"
args=()
for file in {0000..0256}; do args+=("$file.tower" "$file.o"); done
"$p/session" 0000.tower 0000.o "${args[@]}" > objects.log
grep '^recordings=3 .* histories=4 unresolved=0 cancelled_misses=0$' objects.log
grep '^splices=342 .* revision=319$' objects.log
grep -m1 '^path=0 cancel=0 ops=[1-9][0-9]* writes=0 visible=0 ' objects.log
grep -m1 '^path=[1-3] cancel=0 .* visible=[1-9]' objects.log
cmp accepted.o 0256.o
# A wrong oracle must stop at the selected path, before writing the final file.
mkdir negative
cd negative
rc=0
SLICE_LEARN_DIR="$PWD" "$p/session" ../0000.tower ../0000.o ../0001.tower ../0002.o > mismatch.log || rc=$?
test "$rc" = 1
grep -F 'Reference mismatch for ../0001.tower using recording 0' mismatch.log
test ! -e accepted.o
