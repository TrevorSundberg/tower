#!/bin/bash
set -euo pipefail
d=$PWD/.density
tc=$d/input/driver/towerc
mkdir -p "$d/oracle"
cd "$d/oracle"
"$tc" "$d/stock/webgpu/shaders/draw_color.tower" --library --jobs 1 -o pixel.o
"$tc" "$d/input/oracles/cpu_rgb_push.tower" --library --jobs 1 -o oracle.o
"$tc" --link-executable pixel.o oracle.o "$d/out/replay/guest-host-library.o" -o cpu
"$tc" "$d/out/compare_rgb.tower" --library --jobs 1 -o compare.o
"$tc" --link-executable compare.o "$d/out/replay/guest-host-library.o" -o compare
