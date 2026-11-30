#!/bin/bash
set -euo pipefail
D=$PWD/.work; mode=$1; log=$2
export ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 TSAN_OPTIONS=halt_on_error=1
export LD_PRELOAD=$D/root/usr/lib/x86_64-linux-gnu/libvulkan_lvp.so
"$D/build/$mode" --display 1 --exclusive 1600 900 60000 1000 --adapter 0 --frames 36 > "$D/evidence/$log/game.log" 2> "$D/evidence/$log/sanitizer.log"
rg -x 'presented_frames=36' "$D/evidence/$log/game.log"
