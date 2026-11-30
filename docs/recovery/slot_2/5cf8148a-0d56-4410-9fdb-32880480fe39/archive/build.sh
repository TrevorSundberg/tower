#!/bin/bash
set -eu
. build/startup_display/env.sh
tc=bootstrap/linux-x64/towerc
opts=(--emit object --jobs 1 --target x86_64-linux-gnu --foundation "$PWD/scaffolding/foundation.tower")
taskset -c 2 /usr/bin/time -v -o "$ev/candidate-build.time" "$tc" scaffolding/examples/tower_vulkan_window.tower "${opts[@]}" -o "$d/game.o"
"$tc" --link-executable "$d/game.o" --link "$d/runtime.o" --link "$lib/libvulkan.so.1" --link /usr/lib/x86_64-linux-gnu/libatomic.so.1 --link "$sdl/libSDL3.so.0" --sysroot / -o "$d/game"
