#!/usr/bin/env bash
# Compile the repaired Foundation bytes with the ordinary optimized backend.
set -euo pipefail
p=$(realpath "${1:?private build}")
export tc=$(realpath "${2:?ordinary towerc}")
export src=$(realpath "${3:?three-file projects from imports.sh modules}")
d=$(realpath -ms "${4:?new native output directory}")
mkdir "$d"
cd "$d"
mkdir captures
printf '%s\0' {0000..0256} | xargs -0 -P "${TOWER_BUILD_JOBS:-4}" -n1 bash -c '
    set -eu
    "$tc" "$src/$1/main.tower" --jobs 1 --emit foundation -o "$1.foundation"
    "$tc" "$src/$1/main.tower" --jobs 1 --emit exe -o "$1.foundation.exe"
    "./$1.foundation.exe" > "$1.stdout"
' --
export SLICE_PAGE_FILTER=1 SLICE_EARLY_EXIT=1 SLICE_SKIP_PREFIX=1 SLICE_RESTART=1
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1 SLICE_GROUPS=1
export SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 BATCH_SLICE=1 SLICE_PATHS=3 SLICE_SPLICE=1
export SLICE_TRAIN=1 SLICE_ONLINE=1 SLICE_FILTER=1 SLICE_RECENT_LENGTH=1
export SLICE_ENTRY="$src/0000/main.tower" SLICE_MODULES=other.tower:dep.tower
export SLICE_LEARN_DIR="$d/captures" SLICE_NATIVE="$tc"
unset SLICE_EMIT SLICE_LIBRARY SLICE_INSPECT SLICE_SWEEP SLICE_LLVM
args=()
for file in {0000..0256}; do args+=("$src/$file" "$file.foundation"); done
"$p/session" "$src/0000" 0000.foundation "${args[@]}" > native.log
grep '^native_builds=294 native_reused=25 ' native.log
grep '^recordings=2 .* histories=3 unresolved=0 cancelled_misses=1$' native.log
grep '^splices=342 .* revision=319$' native.log
cmp accepted.exe 0256.foundation.exe
./accepted.exe > actual
cmp actual 0256.stdout
