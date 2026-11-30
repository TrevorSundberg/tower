#!/usr/bin/env bash
set -euxo pipefail
. build/list_display_modes/env.sh
tc=bootstrap/linux-x64/towerc
for arch in arm64 x86_64; do
    "$tc" "$ev/bundle_entry.tower" --library --emit object --target "$arch-apple-macos11" --jobs 1 --foundation "$PWD/scaffolding/foundation.tower" -o "$d/mac-$arch.o"
    llvm-nm-19 -u "$d/mac-$arch.o" | grep -E 'SDL_GetDisplays|SDL_GetFullscreenDisplayModes'
done
"$tc" scaffolding/examples/tower_vulkan_window_win64.tower --emit object --target x86_64-w64-windows-gnu --jobs 1 --foundation "$PWD/scaffolding/foundation.tower" -o "$d/win-x64.o"
llvm-nm-19 -u "$d/win-x64.o" | grep -E 'SDL_GetDisplays|SDL_GetFullscreenDisplayModes'
