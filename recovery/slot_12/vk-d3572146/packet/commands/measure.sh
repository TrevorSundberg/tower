#!/usr/bin/env bash
set -euxo pipefail
source /tmp/tower12/env
w=/var/tmp/vk-d3572146
build=$1
log=$w/packet/logs
for i in 1 2 3; do
    "$w/out/timing/usr/bin/time" -o "$log/$build-time-$i.txt" -f 'wall_s=%e user_s=%U sys_s=%S maxrss_KiB=%M exit=%x' "$w/out/$build/readback_fixture" 0 > "$log/$build-run-$i.log" 2>&1
    tail -1 "$log/$build-run-$i.log" | grep -Fx 'draw-tower-rgba8/v1 passed'
done
