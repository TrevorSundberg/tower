#!/bin/bash
set -euxo pipefail
source .lsan/out/env.sh
for version in base release; do
 dir=$w/plain_$version/bin
 mkdir -p "$dir"; cd "$dir"
 llc -relocation-model=pic -function-sections -data-sections -filetype=obj "$w/$version/bin/window.ll" -o window.o
 cc -Wl,--gc-sections,-Map,"$o/plain_$version.map" window.o "$root/input/window/runtime.o" "$sdl/libSDL3.so.0" "$lib/libvulkan.so.1" -latomic -o tower_vulkan_window
 cp "$w/$version/bin/run" "$root"/input/shaders/*.spv .
done
