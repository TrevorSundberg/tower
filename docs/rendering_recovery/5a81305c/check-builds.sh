#!/bin/bash
set -euo pipefail
D=$PWD/.work; B=$D/build; E=$D/evidence
tc=$PWD/bootstrap/linux-x64/towerc
f=$PWD/scaffolding/foundation.tower
lib=$D/root/usr/lib/x86_64-linux-gnu
sdl=$D/public/tower-vulkan-window/lib/libSDL3.so.0
"$tc" --test scaffolding/library/graphics/display_mode.tower --jobs 1
"$tc" scaffolding/tests/window_rejected_display.tower --library --emit object --jobs 1 --foundation "$f" -o "$B/redirect.o"
clang-19 -Wl,-rpath-link,"$lib" -Wl,--wrap=SDL_SetWindowFullscreenMode "$B/game.o" "$B/redirect.o" "$B/runtime.o" "$sdl" "$lib/libvulkan.so.1" -latomic -o "$B/redirect"
"$tc" scaffolding/tools/instrument_llvm.tower --emit object --jobs 1 --foundation "$f" -o "$B/instrument.o"
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_print,tower_reallocate,tower_trap bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$B/tool-runtime.bc"
llc-19 -relocation-model=pic -filetype=obj "$B/tool-runtime.bc" -o "$B/tool-runtime.o"
clang-19 "$B/instrument.o" "$B/tool-runtime.o" -lLLVM-19 -latomic -o "$B/instrument"
"$tc" scaffolding/examples/tower_vulkan_window.tower --emit llvm-optimized --target x86_64-linux-gnu --jobs 1 --foundation "$f" -o "$B/game.ll"
for mode in address thread; do
  "$B/instrument" "$mode" "$B/game.ll" "$B/$mode.ll"
  llc-19 -relocation-model=pic -filetype=obj "$B/$mode.ll" -o "$B/$mode.o"
  clang-19 -Wl,-rpath-link,"$lib" -fsanitize="$mode" -Wl,-Map,"$E/$mode.map" "$B/$mode.o" "$B/runtime.o" "$sdl" "$lib/libvulkan.so.1" -latomic -o "$B/$mode"
done
