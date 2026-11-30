#!/bin/bash
set -euxo pipefail
source .lsan/out/env.sh
for version in base release; do
 src=$w/$version/scaffolding
 dir=$w/$version/bin
 mkdir -p "$dir"
 cd "$dir"
 "$tc" "$src/examples/tower_vulkan_window.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$src/bedrock.tower" --foundation "$src/foundation.tower" --emit llvm-optimized -o window.ll --depfile window.d
 if [[ $version = base ]]; then
 "$tc" "$w/release/scaffolding/tools/instrument_llvm.tower" --library --emit llvm-optimized --foundation "$w/release/scaffolding/foundation.tower" -o instrument.ll
 llc -relocation-model=pic -filetype=obj instrument.ll -o instrument.o
 clang -Wl,--gc-sections instrument.o "$root/input/window/runtime.o" -lLLVM-19 -o "$w/instrument"
 fi
 "$w/instrument" address window.ll window-address.ll
 llc -relocation-model=pic -function-sections -data-sections -filetype=obj window-address.ll -o san.o
 clang -fsanitize=address -Wl,--gc-sections,-Map,"$o/$version.map",--dependency-file=san.d san.o "$root/input/window/runtime.o" "$sdl/libSDL3.so.0" "$lib/libvulkan.so.1" -latomic -o tower_vulkan_window
 cp "$src/examples/vulkan_generated_draw/run" .
 cp "$root"/input/shaders/*.spv .
 sha256sum window.ll tower_vulkan_window
done
