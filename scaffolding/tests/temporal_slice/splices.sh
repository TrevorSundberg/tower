#!/usr/bin/env bash
# Compare full-image replay and the shared byte edit API on identical inputs.
set -euo pipefail
p=$(realpath "${1:?private build}")
src=$(realpath "${2:?composition.sh corpus}")
out=$(realpath -ms "${3:?new output directory}")
mkdir "$out"
cd "$src"
export SLICE_EMIT=c SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1
export SLICE_GROUPS=1 SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 BATCH_SLICE=1 SLICE_PATHS=1
export SLICE_PAGE_FILTER=1 SLICE_EARLY_EXIT=1 SLICE_SKIP_PREFIX=1 SLICE_RESTART=1
unset SLICE_TRAIN SLICE_ONLINE SLICE_SPLICE SLICE_SWEEP SLICE_LLVM SLICE_INSPECT
args=()
for file in {0000..1024}.tower; do args+=("$file" "${file%.tower}.cold"); done
for mode in image splice; do
    if [[ $mode == splice ]]; then export SLICE_SPLICE=1; fi
    "$p/session" 0000.tower "$out/$mode.c" "${args[@]}" > "$out/$mode.log"
    cmp "$out/$mode.c" 0000.cold
    grep '^path=' "$out/$mode.log" | sed 's/ ns=.*//' > "$out/$mode.paths"
    test "$(wc -l < "$out/$mode.paths")" = 1359
    grep '^accepted=1265 cancelled=94 refused=0 switched=0 ' "$out/$mode.log"
done
cmp "$out/image.paths" "$out/splice.paths"
grep '^splices=1359 .* revision=1266$' "$out/splice.log"
