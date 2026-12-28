#!/usr/bin/env bash
# Stress proposals in memory and check exported samples in ordinary processes.
set -euo pipefail
legacy=0
if [[ ${1:-} == --legacy ]]; then legacy=1; shift; fi
p=$(realpath "${1:?private build}")
tc=$(realpath "${2:?ordinary towerc}")
d=$(realpath -ms "${3:?new sample directory}")
size=${4:?small, distinct, large, resize, resize-alias, resize-functions or decimal}
count=${5:?number of proposals}
if [[ $size == decimal && $# != 8 || $size != decimal && $# != 5 ]]; then
    echo "Expected [--legacy] BUILD TOWERC DIR SERIES COUNT and SOURCE FIELD START for decimal" >&2
    exit 2
fi
if (( legacy )); then
    [[ -x $p/session ]] || { echo "Build with --legacy first" >&2; exit 2; }
    [[ $size != resize* ]] || { echo "$size requires the compiler guest" >&2; exit 2; }
else
    [[ -x $p/compiler/check ]] || { echo "Build with --compiler first" >&2; exit 2; }
    [[ ${SLICE_EMIT:-foundation} == foundation ]] || { echo "Compiler guest sweeps emit Foundation" >&2; exit 2; }
    [[ $count =~ ^[1-9][0-9]{0,6}$ ]] || { echo "Expected 1 to 9999999 proposals" >&2; exit 2; }
fi
export tc SLICE_EMIT="${SLICE_EMIT:-foundation}"
flags=(--jobs 1 --emit "$SLICE_EMIT")
case "$SLICE_EMIT" in
    c) flags+=(--no-optimize);;
    foundation) ;;
    *) echo "Unsupported replay output $SLICE_EMIT" >&2; exit 2;;
esac
status=0
entry=
initial="$d/main.$SLICE_EMIT"
mkdir "$d" "$d/src" "$d/out"
if (( !legacy )); then
    measure=--check-time
    if [[ -f $p/compiler/peak.ll ]]; then measure=--check-peak; fi
    args=("$d" "$size" "$count")
    if [[ $size == decimal ]]; then
        source=$(realpath -e "${6:?decimal source}")
        args+=("$source" "${7:?decimal field}" "${8:?first replacement}")
    fi
    (cd "$(dirname "$0")/../../.." && /usr/bin/time -v -o "$d/session.time" \
        "$p/compiler/check" "$measure" --sweep "${args[@]}") > "$d/session.log" || status=$?
    if (( status != 0 )); then tail -6 "$d/session.log"; exit "$status"; fi
    cancelled=$((count/11))
    accepted=$((count-cancelled))
    grep -Fx "proposals=$count accepted=$accepted cancelled=$cancelled" "$d/session.log" ||
        { echo "Unexpected publication or cancellation count" >&2; exit 1; }
    tail -n 1 "$d/session.log" | grep -Eq "^generic revisions=$accepted .* over_time=0 discarded=$cancelled .* discard_over_time=0 .* restore_over_time=0 differential passed$" ||
        { echo "Missing or failed compiler timing totals in $d/session.log" >&2; exit 1; }
    if [[ $measure == --check-peak ]]; then
        grep -Fx "measured=$accepted over_peak=0" "$d/session.log" ||
            { echo "Incomplete peak measurement" >&2; exit 1; }
    fi
    sources=$(find "$d/out" -type f -name '*.tower' -printf . | wc -c)
    repaired=$(find "$d/out" -type f -name '*.repaired' -printf . | wc -c)
    limits=$(find "$d/out" -type f -name '*.limit-plain' -printf . | wc -c)
    [[ $sources == "$count" && $((repaired+limits)) == "$count" ]] ||
        { echo "Expected $count pairs, got $sources sources, $repaired results and $limits limits" >&2; exit 1; }
    initial_limit=0
    if [[ -f $d/main.limit-plain ]]; then initial="$d/main.limit-plain"; initial_limit=1; fi
    echo "initial_limit=$initial_limit repaired=$repaired recording_limits=$limits" | tee -a "$d/session.log"
    # Still compare every exported sample with the CLI. Only the two
    # 24-function workloads exercise the recording boundary here.
    if [[ $size != large && $size != distinct ]] && (( initial_limit || limits )); then
        echo "$size requires Foundation for the initial image and all $count proposals. See $d/session.log" >&2
        status=1
    fi
    if [[ $size == resize-alias ]]; then entry="$d/src/main.tower"; fi
    "$tc" "${entry:-$d/src/0000.tower}" "${flags[@]}" -o "$d/0000.cold"
else
    # Historical session builds may still have samples to check on exit 3.
    if [[ $size == decimal ]]; then
        cp "${6:?decimal source}" "$d/src/0000.tower"
        export SLICE_FIELD="${7:?decimal field}" SLICE_START="${8:?first replacement}"
    else
        "$p/generate" "$d/src" number "$size"
    fi
    "$tc" "$d/src/0000.tower" "${flags[@]}" -o "$d/0000.cold"
    SLICE_SWEEP="$d/out" /usr/bin/time -v -o "$d/session.time" "$p/session" "$d/src/0000.tower" \
        "$d/main.$SLICE_EMIT" "$size" "$count" > "$d/session.log" || status=$?
    if (( status != 0 && status != 3 )); then tail -6 "$d/session.log"; exit "$status"; fi
    grep "^proposed=" "$d/session.log"
fi
cmp "$initial" "$d/0000.cold"
head -4 "$d/session.log"
find "$d/out" -name '*.tower' -print0 | xargs -r -0 -P "${TOWER_BUILD_JOBS:-4}" -n 1 bash -c '
    set -eu
    file=$2
    source=$file
    if [[ -n $1 ]]; then
        # Each CLI process resolves its own dep.tower beside the unchanged main.
        project=${1%/*}/${file##*/}
        project=${project%.tower}
        mkdir "$project"
        cp "$1" "$project/main.tower"
        cp "$file" "$project/dep.tower"
        source="$project/main.tower"
    fi
    flags=(--jobs 1 --emit "$SLICE_EMIT")
    if [[ $SLICE_EMIT == c ]]; then flags+=(--no-optimize); fi
    /usr/bin/time -f "%e %U %M" -o "${file%.tower}.time" "$tc" "$source" "${flags[@]}" -o "${file%.tower}.cold"
    expected=${file%.tower}.repaired
    if [[ -f ${file%.tower}.limit-plain ]]; then expected=${file%.tower}.limit-plain; fi
    cmp "${file%.tower}.cold" "$expected"
    if [[ $SLICE_EMIT == c ]]; then
        result=${file%.tower}
        clang -std=c89 -x c "$result.repaired" -o "$result.exe"
        "$result.exe" > "$result.actual"
        "$tc" "$file" --jobs 1 --interpret > "$result.expected"
        cmp "$result.actual" "$result.expected"
    fi
' -- "$entry"
exit "$status"
