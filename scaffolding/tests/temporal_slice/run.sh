#!/usr/bin/env bash
# Foreign compiler invocations and timing. All edited sources and assertions are Tower-owned.
set -euo pipefail
[[ ${1:-} == --legacy ]] || { echo "Use sweep.sh for the compiler guest or run.sh --legacy for historical controls" >&2; exit 2; }
shift
p=$(realpath "${1:?private build}")
[[ -x $p/session ]] || { echo "Build with --legacy first" >&2; exit 2; }
tc=$(realpath "${2:?ordinary towerc}")
d=$(realpath -ms "${3:?new output directory}")
mkdir "$d"
export tc BATCH_SLICE=1
export LC_ALL=C
for name in "${@:4}"; do
    group=$d/$name
    mkdir "$group"
    "$p/generate" "$group" "${name%-*}" "${name#*-}"
    printf '%s\0' "$group"/*.tower | xargs -0 -P "${TOWER_BUILD_JOBS:-4}" -n 1 bash -c '
        file=$1
        /usr/bin/time -f "%e %U %M" -o "${file%.tower}.time" "$tc" "$file" --jobs 1 --emit foundation -o "${file%.tower}.cold"
    ' --
    args=()
    for file in "$group"/*.tower; do
        args+=("$file" "${file%.tower}.cold")
    done
    /usr/bin/time -v -o "$group/session.time" "$p/session" "$group/0000.tower" "$group/guest.foundation" \
        "${args[@]}" > "$group/session.log" || { tail -8 "$group/session.log"; exit 1; }
    cmp "$group/0000.cold" "$group/guest.foundation"
    head -4 "$group/session.log"
    tail -3 "$group/session.log"
done
if [[ $# -lt 4 ]]; then echo 'Select text-small, text-large, number-small or number-large.' >&2; exit 2; fi
