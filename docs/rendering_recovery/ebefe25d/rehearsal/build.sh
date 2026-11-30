#!/usr/bin/env bash
set -euxo pipefail
repo=$PWD
d=$repo/build/monitor
ev=$d/evidence/rehearsal
tc=$d/compiler/build/native/towerc
lib=$d/linux/tower-vulkan-window/lib
export LD_LIBRARY_PATH="$lib:$d/tools/usr/lib/x86_64-linux-gnu"
cd "$d/linux"
"$tc" "$ev/planner.tower" --library --jobs 1 --emit llvm-optimized --foundation "$repo/scaffolding/foundation.tower" -o planner.ll
opt-19 -S -mtriple=x86_64-unknown-linux-gnu -passes=internalize,globaldce -internalize-public-api-list=main planner.ll -o planner-only.ll
clang-19 -target x86_64-unknown-linux-gnu -O2 -c planner-only.ll -o planner.o
"$tc" "$ev/linux_bounds.tower" --library --jobs 1 --foundation "$repo/scaffolding/foundation.tower" -o bounds.o
ln -sfn "$d/sdk/SDL3.framework/Headers" SDL3
clang-19 -I . -I "$d/sdk/SDL3.framework/Headers" -c "$ev/inventory_bridge.c" -o bridge.o
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_strict_float_binary,tower_strict_float_from_integer,tower_strict_float_to_integer,tower_trap "$d/compiler/build/native/share/tower/runtime-host-linux-x64.ll" -o runtime.bc
llc-19 -relocation-model=pic -filetype=obj runtime.bc -o runtime.o
cc -Wl,-Map,plan.map planner.o bridge.o bounds.o runtime.o "$lib/libSDL3.so.0" -lm -o plan
"$tc" "$d/pkg/bundle_entry.tower" --library --jobs 1 --foundation "$d/source/scaffolding/foundation.tower" -o game.o
cc -Wl,--wrap=main,--defsym,__wrap_main=bundle_main game.o runtime.o "$lib/libSDL3.so.0" "$d/tools/usr/lib/x86_64-linux-gnu/libvulkan.so.1" -latomic -lm -o game
