#!/usr/bin/env bash
# Stress proposals in memory. Compile every non-refused candidate in a separate ordinary process.
set -euo pipefail
p=$(realpath "${1:?private build}")
tc=$(realpath "${2:?ordinary towerc}")
d=$(realpath -ms "${3:?new sample directory}")
size=${4:?small, distinct, large or decimal}
count=${5:?number of proposals}
export tc SLICE_EMIT="${SLICE_EMIT:-foundation}"
flags=(--jobs 1 --emit "$SLICE_EMIT")
case "$SLICE_EMIT" in
    c) flags+=(--no-optimize);;
    foundation) ;;
    *) echo "Unsupported replay output $SLICE_EMIT" >&2; exit 2;;
esac
mkdir "$d" "$d/src" "$d/out"
if [[ $size == decimal ]]; then
    cp "${6:?decimal source}" "$d/src/0000.tower"
    export SLICE_FIELD="${7:?decimal field}" SLICE_START="${8:?first replacement}"
else
    "$p/generate" "$d/src" number "$size"
fi
"$tc" "$d/src/0000.tower" "${flags[@]}" -o "$d/0000.cold"
SLICE_SWEEP="$d/out" /usr/bin/time -v -o "$d/session.time" "$p/session" "$d/src/0000.tower" \
    "$d/main.$SLICE_EMIT" "$size" "$count" > "$d/session.log" || { tail -6 "$d/session.log"; exit 1; }
cmp "$d/main.$SLICE_EMIT" "$d/0000.cold"
head -4 "$d/session.log"
grep "^proposed=" "$d/session.log"
find "$d/out" -name '*.tower' -print0 | xargs -r -0 -P "${TOWER_BUILD_JOBS:-4}" -n 1 bash -c '
    set -eu
    file=$1
    flags=(--jobs 1 --emit "$SLICE_EMIT")
    if [[ $SLICE_EMIT == c ]]; then flags+=(--no-optimize); fi
    /usr/bin/time -f "%e %U %M" -o "${file%.tower}.time" "$tc" "$file" "${flags[@]}" -o "${file%.tower}.cold"
    cmp "${file%.tower}.cold" "${file%.tower}.repaired"
    if [[ $SLICE_EMIT == c ]]; then
        result=${file%.tower}
        clang -std=c89 -x c "$result.repaired" -o "$result.exe"
        "$result.exe" > "$result.actual"
        "$tc" "$file" --jobs 1 --interpret > "$result.expected"
        cmp "$result.actual" "$result.expected"
    fi
' --
