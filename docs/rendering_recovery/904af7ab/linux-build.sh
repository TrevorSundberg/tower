#!/usr/bin/env bash
set -euxo pipefail
. .work/paths
cd "$B"
opt -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_reallocate,tower_trap,tower_print,tower_strict_float_binary,tower_strict_float_from_integer "$K/bin/share/tower/runtime-host-linux-x64.ll" -o runtime.bc
llc -relocation-model=pic -function-sections -data-sections -filetype=obj runtime.bc -o runtime.o
for build in before after ordinary; do
    src=$ROOT/scaffolding
    entry=$W/out/bundle_entry.tower
    link=(-Wl,--wrap=main,--defsym=__wrap_main=bundle_main)
    case $build in
        before) src=$W/baseline/scaffolding; entry=$W/before/bundle_entry.tower ;;
        ordinary) entry=$src/examples/tower_vulkan_window.tower; link=() ;;
    esac
    "$K/towerc" "$entry" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$src/bedrock.tower" --foundation "$src/foundation.tower" --emit llvm-optimized -o "$build.ll"
    llc -relocation-model=pic -function-sections -data-sections -filetype=obj "$build.ll" -o "$build.o"
    clang-19 -pie -Wl,--gc-sections,-rpath-link,"$S" "${link[@]}" "$build.o" runtime.o "$OLDK/lib/libSDL3.so.0" "$S/libvulkan.so.1" -latomic -Wl,-Map,"$E/$build.map" -o "$L/$build"
done
