#!/usr/bin/env bash
set -euo pipefail
source build/mac-diag/run.env
mkdir "$d/receipts/timing"
cd "$d/receipts/timing"
exec 9>>/tmp/tower-host4-timing.lock
flock -w 60 9
for round in 0 1 2 3 4; do
 modes=(baseline generated-draw staging-quiet-tag staging-host-only trace-reused-staging)
 if ((round % 2)); then modes=(trace-reused-staging staging-host-only staging-quiet-tag generated-draw baseline); fi
 for mode in "${modes[@]}"; do
  exe=candidate; flag=$mode
  if [[ $mode == baseline ]]; then exe=baseline; flag=generated-draw; fi
  stem="$round-$mode"
  /usr/bin/time -f '%e %U %S %M %x' -o "$stem.time" timeout -k 5s 45s "$d/native/$exe" "--$flag" --adapter 0 >"$stem.stdout" 2>"$stem.stderr"
  cmp "$d/receipts/base/frames.bin" frames.bin
  sha256sum frames.bin >"$stem.sha256"
 done
done
