#!/bin/bash
set -eu -o pipefail
source .lsan/out/env.sh
awk -F'\t' 'NR>1 && $1 ~ /^(base-flat|release-flat|release-perspective)-/ {
 n++; resize=($1~/resize/); sync=($1~/-on-/);
 b=(resize?11168:5584)+(sync?3735:0);
 c=(resize?6:3)+(sync?11:0);
 if($2!=1 || $3!=300 || $4!=b || $5!=c || $10!=3){print "unexpected",$0;bad++}
 }END{print n,"matched launches";exit(n!=32 || bad!=0)}' "$o/runs.tsv"
test "$(grep -c 'identical complete stack multiset$' "$o/repeat-check")" = 16
for rep in 1 2; do for kind in fixed edit-resize; do
 grep -q 'Inserted device layer "VK_LAYER_KHRONOS_validation"' "$o/release-perspective-$kind-no_sync-$rep/loader.log"
 if grep -q 'Inserted device layer' "$o/release-perspective-$kind-off-$rep/loader.log"; then exit 1; fi
done; done
test "$(cat "$o/setup-exits" | awk '$3==0' | wc -l)" = 4
cmp "$w/release/bin/window.ll" "$root/input/window/window.ll"
for ver in base release; do for schedule in fixed edit resize edit-resize; do
 cmp "$o/$ver-flat-$schedule-on-1/pixels" "$o/release-flat-$schedule-on-2/pixels"
done; done
for state in initial:original middle:edited final:resized; do cmp "$o/release-perspective-edit-resize-on-1/${state%:*}.ppm" "$root/input/final-perspective/${state#*:}.ppm"; done
