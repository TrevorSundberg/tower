#!/bin/bash
set -eu
# From the private parent, pass the public checkout and run name.
repo=$(realpath "$1")
rev=c69e7aa84274517059c2f3ef67b27a6cf031be97
src=scaffolding/examples/shader_vertex_color
mkdir -p reference/webgpu
git -C "$repo" show "$rev:$src/raster_oracle.tower" > reference/raster_oracle.tower
git -C "$repo" show "$rev:$src/webgpu/fixture.tower" > reference/fixture.in
dims=$(sed -E 's/.*swapchain_width=([0-9]+) swapchain_height=([0-9]+)/\1x\2/' evidence/"$2"/*.chain | sort -u)
for dim in $dims; do
 w=${dim%x*}; h=${dim#*x}
 sed -e "s/FrameWidth: i32 = 64/FrameWidth: i32 = $w/" -e "s/FrameHeight: i32 = 32/FrameHeight: i32 = $h/" reference/fixture.in > reference/webgpu/fixture.tower
 mkdir -p "reference/$dim"
 (cd "reference/$dim"
 "$repo/bootstrap/linux-x64/towerc" ../webgpu/fixture.tower --library --jobs 1 --emit llvm-optimized -o ref.ll
 llc-19 -relocation-model=pic -filetype=obj ref.ll -o ref.o
 cc -Wl,--gc-sections ref.o -o ref
 ./ref
 test "$(wc -c < original.rgba)" = "$((4*w*h))"
 test "$(wc -c < swapped.rgba)" = "$((4*w*h))"
 sha256sum *.rgba)
done
cmp reference/64x32/original.rgba s4/oracle/original.rgba
cmp reference/64x32/swapped.rgba s4/oracle/swapped.rgba
