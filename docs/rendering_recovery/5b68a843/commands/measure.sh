#!/usr/bin/env bash
set -euo pipefail
d=$PWD/build/qualification
apps=(baseline candidate candidate)
modes=(generated-draw generated-draw generated-draw-shared-fence)
for round in 1 2 3 4; do
    order=(0 1 2)
    if (( round % 2 == 0 )); then order=(2 1 0); fi
    for i in "${order[@]}"; do
        report="perf-$round-$i"
        "$d/run-local" "${apps[i]}" "${modes[i]}" "$report"
        cmp "$d/evidence/warm-base/sha256" "$d/evidence/$report/sha256"
    done
done
