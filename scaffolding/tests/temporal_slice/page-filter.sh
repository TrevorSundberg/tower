#!/usr/bin/env bash
# Compare recording with identical guest code, source order and repair options.
set -euo pipefail
t=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "${1:?private build}")
d=$(realpath "${2:?decimal corpus}")
fresh=$(realpath "${3:?held-out corpus}")
out=$(realpath -ms "${4:?new results directory}")
mkdir "$out"
for mode in off on; do
    unset SLICE_PAGE_FILTER
    if [[ $mode == on ]]; then export SLICE_PAGE_FILTER=1; fi
    "$p/session" --check-memory > "$out/$mode.memory"
    bash "$t/online.sh" "$p" "$d" "$out/$mode" "$fresh" > "$out/$mode.log"
    # Only elapsed time may differ on a repair. Include rejected attempts.
    sed 's/ ns=.*//' "$out/$mode/stream.results" > "$out/$mode.paths"
    printf '%s\n' "$mode"
    cat "$out/$mode.log"
done
cmp "$out/off.memory" "$out/on.memory"
cmp "$out/off.paths" "$out/on.paths"
diff -qr "$out/off/stream" "$out/on/stream"
