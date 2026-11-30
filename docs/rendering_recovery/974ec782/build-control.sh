#!/usr/bin/env bash
set -euxo pipefail
. build/linux-env
cd "$l"
"$tc" "$r/build/review/bundle_entry.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$r/scaffolding/bedrock.tower" --foundation "$r/scaffolding/foundation.tower" --emit llvm-optimized -o window.ll
opt -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_trap,tower_strict_float_binary,tower_strict_float_from_integer,tower_strict_float_to_integer "$(dirname "$tc")/share/tower/runtime-host-linux-x64.ll" -o runtime.bc
llc -relocation-model=pic -function-sections -data-sections -filetype=obj runtime.bc -o runtime.o
llc -relocation-model=pic -function-sections -data-sections -filetype=obj window.ll -o window.o
clang-19 -pie -Wl,-rpath-link,"$r/build/public/tools/usr/lib/x86_64-linux-gnu" -Wl,--gc-sections,--wrap=main,--defsym=__wrap_main=bundle_main,-Map,"$e/linux.map" window.o runtime.o "$l/libSDL3.so.0" "$r/build/public/tools/usr/lib/x86_64-linux-gnu/libvulkan.so.1" -latomic -lm -o resources/window
cd capture
timeout 90 ../resources/window --generated-draw --adapter 0 > "$e/linux-control.log" 2>&1
wc -c frames.bin
sha256sum frames.bin
