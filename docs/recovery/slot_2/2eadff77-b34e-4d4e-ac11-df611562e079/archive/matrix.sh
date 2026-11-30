#!/bin/bash
set -eu
for layer in on off no_sync; do
 for rep in 1 2; do
  for pair in base:flat release:flat release:perspective; do
   ver=${pair%:*}; scene=${pair#*:}
   if [[ $layer != on && $pair != release:perspective ]]; then continue; fi
   for schedule in fixed edit resize edit-resize; do
    if [[ $layer != on && $schedule != fixed && $schedule != edit-resize ]]; then continue; fi
    echo "running $pair $schedule $layer $rep"
    bash .lsan/out/launch.sh "$ver" "$scene" "$schedule" "$layer" "$rep" || { rc=$?; echo "harness failure $rc"; exit "$rc"; }
   done
  done
 done
done
