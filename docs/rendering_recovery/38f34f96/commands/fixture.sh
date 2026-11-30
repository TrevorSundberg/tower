#!/bin/bash
set -euo pipefail
source "${VSYNC_ENV:-.vsync/e/commands/env}"
B="$R/build/fixture"; mkdir -p "$B"; cd "$B"
"$P/towerc" "$S/tests/window_vsync_recording.tower" --library --jobs 1 --bedrock "$S/bedrock.tower" --foundation "$S/foundation.tower" --target x86_64-unknown-linux-gnu --emit llvm-optimized -o fixture.ll
llc -relocation-model=pic -function-sections -data-sections -filetype=obj fixture.ll -o fixture.o
opt -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_reallocate,tower_trap,tower_print,tower_strict_float_binary,tower_strict_float_from_integer "$P/window_source/runtime-host-linux-x64.ll" -o runtime.bc
llc -relocation-model=pic -function-sections -data-sections -filetype=obj runtime.bc -o runtime.o
x86_64-linux-gnu-ld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 --gc-sections "$L/Scrt1.o" fixture.o runtime.o --wrap=main --wrap=vkAcquireNextImageKHR --wrap=vkGetPhysicalDeviceSurfacePresentModesKHR "$P/lib/libSDL3.so.0" "$L/libvulkan.so.1" "$L/libatomic.so.1" "$L/libc.so.6" -Map=fixture.map -o fixture
env -u DISPLAY LD_LIBRARY_PATH="$P/lib:$L" ./fixture
