#!/usr/bin/env bash
# Edit only the imported file. Compile each complete project independently.
set -euo pipefail
p=$(realpath "${1:?private build}")
tc=$(realpath "${2:?ordinary towerc}")
src=$(realpath "${3:?composition.sh corpus}")
d=$(realpath -ms "${4:?new output directory}")
mkdir "$d"
cd "$d"
mkdir {0000..1024}
corpus=${5:-imports}
"$p/generate" "$d" "$corpus" "$src/"{0000..1024}.tower
export tc
printf '%s\0' */main.tower | xargs -0 -P "${TOWER_BUILD_JOBS:-4}" -n1 bash -c '
    set -eu
    "$tc" "$1" --jobs 1 --emit c --no-optimize -o "${1%.tower}.cold"
' --
export SLICE_EMIT=c SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1
export SLICE_GROUPS=1 SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 BATCH_SLICE=1 SLICE_PATHS=1
export SLICE_PAGE_FILTER=1 SLICE_EARLY_EXIT=1 SLICE_SKIP_PREFIX=1 SLICE_RESTART=1
unset SLICE_TRAIN SLICE_ONLINE SLICE_SPLICE SLICE_SWEEP SLICE_LLVM SLICE_INSPECT
args=()
export SLICE_ENTRY=0000/main.tower
unset SLICE_MODULES
suffix=/dep.tower
if [[ $corpus == modules ]]; then
    export SLICE_MODULES=other.tower:dep.tower
    suffix=
fi
for file in {0000..1024}; do args+=("$file$suffix" "$file/main.cold"); done
if [[ $corpus == revisions || $corpus == modules ]]; then
    export SLICE_ONLINE=1 SLICE_TRAIN=1 SLICE_PATHS=3 SLICE_FILTER=1 SLICE_RECENT_LENGTH=1
    sha256sum 0000/*.tower > original.sha256
fi
for mode in image splice; do
    if [[ $mode == splice ]]; then export SLICE_SPLICE=1; fi
    if [[ $corpus == revisions || $corpus == modules ]]; then
        mkdir "$mode"
        SLICE_LEARN_DIR="$mode" "$p/session" "$PWD/0000$suffix" 0000/main.cold \
            "${args[@]}" "${args[@]}" > "$mode.log"
        sha256sum --check --quiet original.sha256
        for i in 0 1 2; do cmp "$mode/capture-0$i" "000$i/main.cold"; done
        grep -E "^(path|recorded)=" "$mode.log" | sed "s/ ns=.*//" > "$mode.paths"
        grep "^recordings=2 .* histories=3 unresolved=0 cancelled_misses=1$" "$mode.log"
        grep "^accepted=2528 cancelled=186 refused=3 switched=2145 " "$mode.log"
        test "$(grep -c "^path=" "$mode.paths")" = 2717
        test "$(tail -n +8 "$mode.paths" | grep -c "^path=refused" || true)" = 0
        "$p/retention" "$mode.log"
        continue
    fi
    "$p/session" "$PWD/0000$suffix" "$mode.c" "${args[@]}" > "$mode.log"
    cmp "$mode.c" 0000/main.cold
    grep '^path=' "$mode.log" | sed 's/ ns=.*//' > "$mode.paths"
    test "$(wc -l < "$mode.paths")" = 1359
    grep '^accepted=1265 cancelled=94 refused=0 switched=0 ' "$mode.log"
done
cmp "image.paths" "splice.paths"
if [[ $corpus == revisions || $corpus == modules ]]; then
    grep "^splices=2717 .* revision=2531$" splice.log
else
    grep '^splices=1359 .* revision=1266$' "splice.log"
fi
if [[ $corpus == modules ]]; then
    unset SLICE_TRAIN SLICE_ONLINE SLICE_SPLICE SLICE_PATHS SLICE_FILTER BATCH_SLICE
    SLICE_INSPECT=source.html "$p/session" "$PWD/0000" initial.c 0024 0024/main.cold > source.log
    cmp initial.c 0000/main.cold
    grep -Fq 'other.tower</b> · 1486 bytes · <a href=#r78>85 changed</a>' source.html
    grep -Fq 'dep.tower</b> · 1527 bytes · <a href=#r1586>79 changed</a>' source.html
    grep -Fq '<tr id=r78><td>78<td><a href=#h78><b>Source byte</b></a><br>other.tower · byte 77<' source.html
    grep -Fq '<tr id=r1586><td>1586<td><a href=#h1586><b>Source byte</b></a><br>dep.tower · byte 99<' source.html
fi
