#!/bin/bash
set -euxo pipefail
. build/startup_display/env.sh
tc=bootstrap/linux-x64/towerc
(cd bootstrap/linux-x64 && sha256sum --quiet -c SHA256SUMS)
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_strict_float_binary,tower_strict_float_from_integer,tower_trap bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$d/runtime.bc"
llc-19 -relocation-model=pic -filetype=obj "$d/runtime.bc" -o "$d/runtime.o"
bash "$ev/build.sh"
"$tc" scaffolding/tests/window_rejected_display.tower --library --emit object --target x86_64-linux-gnu --jobs 1 --foundation "$PWD/scaffolding/foundation.tower" -o "$d/redirect.o"
clang-19 -Wl,--wrap=SDL_SetWindowFullscreenMode "$d/redirect.o" "$d/game.o" "$d/runtime.o" "$lib/libvulkan.so.1" "$sdl/libSDL3.so.0" -latomic -o "$d/redirect"
"$tc" --test scaffolding/library/graphics/display_mode.tower --jobs 1
sha256sum "$d"/{base,game,game.o,redirect} "$tc" "$sdl/libSDL3.so.0"
