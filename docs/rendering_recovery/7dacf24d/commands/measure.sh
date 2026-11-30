#!/usr/bin/env bash
set -euo pipefail
d=$PWD/build/probe
modes=(generated-draw generated-draw staging-quiet-tag staging-split-quiet-tag trace-shared-fence trace-split-fence)
apps=(baseline candidate candidate candidate candidate candidate)
for round in warm 1 2 3 4; do
    order=(0 1 2 3 4 5)
    if [[ $round == 2 || $round == 4 ]]; then order=(5 4 3 2 1 0); fi
    for i in "${order[@]}"; do
        out="perf-$round-$i"
        "$d/run-local" "${apps[i]}" "${modes[i]}" "$out"
        cmp "$d/evidence/base-warm/sha256" "$d/evidence/$out/sha256"
    done
done
