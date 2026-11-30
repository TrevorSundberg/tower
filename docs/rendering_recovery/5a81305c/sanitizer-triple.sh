#!/bin/bash
set -euo pipefail
D=$PWD/.work; B=$D/build; E=$D/evidence
sed 's/^target triple = "x86_64-linux-gnu"$/target triple = "x86_64-unknown-linux-gnu"/' "$B/game.ll" > "$B/linux.ll"
for mode in address thread; do
  "$B/instrument" "$mode" "$B/linux.ll" "$B/$mode.ll"
  llc-19 -relocation-model=pic -filetype=obj "$B/$mode.ll" -o "$B/$mode.o"
  lib=$D/root/usr/lib/x86_64-linux-gnu
  clang-19 -Wl,-rpath-link,"$lib" -fsanitize="$mode" -Wl,-Map,"$E/$mode.map" "$B/$mode.o" "$B/runtime.o" "$D/public/tower-vulkan-window/lib/libSDL3.so.0" "$lib/libvulkan.so.1" -latomic -o "$B/$mode"
  rg 'define.*run_window_frames' "$B/$mode.ll" | head -c500 > "$E/$mode-function.txt" || test "$?" = 141
  sed -n '/^define.*run_window_frames(/,/^}/p' "$B/$mode.ll" | rg '__asan_report_|__tsan_(read|write)|SDL_SetWindowFullscreen\(' > "$E/$mode-accesses.txt"
done
