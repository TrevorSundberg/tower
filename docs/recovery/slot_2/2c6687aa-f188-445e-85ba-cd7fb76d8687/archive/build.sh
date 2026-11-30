#!/usr/bin/env bash
set -euxo pipefail
. build/list_display_modes/env.sh
tc=$PWD/bootstrap/linux-x64/towerc
(cd bootstrap/linux-x64 && sha256sum -c --quiet SHA256SUMS)
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_strict_float_binary,tower_strict_float_from_integer,tower_trap bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$d/runtime.bc"
llc-19 -relocation-model=pic -filetype=obj "$d/runtime.bc" -o "$d/runtime.o"
taskset -c 2 /usr/bin/time -v -o "$ev/final-build.time" "$tc" scaffolding/examples/tower_vulkan_window.tower --emit object --target x86_64-linux-gnu --jobs 1 --foundation "$PWD/scaffolding/foundation.tower" -o "$d/after.o"
"$tc" --link-executable "$d/after.o" --link "$d/runtime.o" --link "$lib/libvulkan.so.1" --link /usr/lib/x86_64-linux-gnu/libatomic.so.1 --link "$sdl" --sysroot / -o "$d/tower_vulkan_window"
"$tc" --test scaffolding/library/graphics/display_mode.tower --jobs 1
