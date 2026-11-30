#!/bin/bash
set -euo pipefail
out=$PWD/.work/build
mkdir -p "$out"
tc=$PWD/bootstrap/linux-x64/towerc
(cd bootstrap/linux-x64 && sha256sum -c --quiet SHA256SUMS)
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_strict_float_binary,tower_strict_float_from_integer,tower_trap bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$out/runtime.bc"
llc-19 -relocation-model=pic -filetype=obj "$out/runtime.bc" -o "$out/runtime.o"
"$tc" scaffolding/examples/tower_vulkan_window.tower --emit object --jobs 1 --target x86_64-linux-gnu --foundation "$PWD/scaffolding/foundation.tower" -o "$out/game.o"
lib=$PWD/.work/root/usr/lib/x86_64-linux-gnu
"$tc" --link-executable "$out/game.o" --link "$out/runtime.o" --link "$lib/libvulkan.so.1" --link "$lib/libatomic.so.1" --link "$PWD/.work/public/tower-vulkan-window/lib/libSDL3.so.0" --sysroot / -o "$out/tower_vulkan_window"
