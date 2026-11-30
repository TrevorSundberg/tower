#!/bin/bash
set -euxo pipefail
source .lsan/out/env.sh
for unit in maps observe; do
 "$tc" "$o/$unit.tower" --library --jobs 1 --foundation "$w/release/scaffolding/foundation.tower" --emit llvm-optimized -o "$w/$unit.ll"
 llc -filetype=obj -function-sections -data-sections -relocation-model=pic "$w/$unit.ll" -o "$w/$unit.o"
done
clang -Wl,--gc-sections "$w/maps.o" "$root/input/window/runtime.o" -o "$w/maps"
mkdir -p "$w/observed/bin"
cd "$w/observed/bin"
clang -no-pie -fsanitize=address -Wl,--gc-sections,-Map,"$o/observed.map",--wrap=tower_allocate,--wrap=tower_deallocate,--wrap=SDL_CreateWindow,--wrap=SDL_DestroyWindow,--wrap=SDL_GetDisplays,--wrap=SDL_GetFullscreenDisplayModes,--wrap=SDL_free "$w/release/bin/san.o" "$w/observe.o" "$root/input/window/runtime.o" "$sdl/libSDL3.so.0" "$lib/libvulkan.so.1" -latomic -o tower_vulkan_window
cp "$w/release/bin/run" "$root"/input/shaders/*.spv .
