#!/bin/bash
set -eu
source "${BORDER_ENV:-.task/evidence/commands/env}"
run() {
 local tag=$1 build=$2
 local attempts=1
 [[ $build != *.tsan ]] || attempts=20
 for ((i=1;i<=attempts;i++)); do
   label=$tag; ((attempts==1)) || label=$tag-$i
   rc=0; bash "$E/commands/san-run.sh" "$label" "$build" "$3" || rc=$?
   echo "$label $rc" >>"$E/san/results"
   if ((rc==0)); then return 0; fi
   if ! rg -q 'personality|unexpected memory mapping|layout is incompatible' "$E/san/$label.log"; then return "$rc"; fi
 done
 return 1
}
run address window.asan 0
outcome=0
for spec in 'leaks window.asan 1' 'baseline-leaks baseline.asan 1' 'hardware-thread window.tsan 0' 'hardware-baseline baseline.tsan 0' 'software-thread window.tsan 0' 'software-baseline baseline.tsan 0' 'software-serial window.tsan 0'; do
 run $spec || outcome=1
done
exit "$outcome"
