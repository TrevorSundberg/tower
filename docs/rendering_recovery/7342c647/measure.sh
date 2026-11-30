#!/usr/bin/env bash
set -euo pipefail
source build/mac-diag/run.env
mkdir "$d/receipts/timing"
cd "$d/receipts/timing"
for round in 0 1 2 3 4 5; do
  modes=(baseline generated-draw trace-reused-staging trace-fresh-staging)
  if (( round % 2 )); then modes=(trace-fresh-staging trace-reused-staging generated-draw baseline); fi
  for mode in "${modes[@]}"; do
    exe=candidate; flag=$mode
    if [[ $mode == baseline ]]; then exe=baseline; flag=generated-draw; fi
    stem=$round-$mode
    /usr/bin/time -o "$stem.time" -f '%e %U %S %M %x' timeout -k 5s 90s "$d/native/$exe" "--$flag" --adapter 0 >"$stem.stdout" 2>"$stem.stderr"
    cmp frames.bin "$d/receipts/base/frames.bin"
    sha256sum frames.bin >"$stem.sha256"
  done
done
