#!/usr/bin/env bash
set -euxo pipefail
d=$PWD/build/mac-diag
src=$1
out=$2
tc=$PWD/bootstrap/linux-x64/towerc
export PATH="/usr/lib/llvm-19/bin:$PATH"
export LD_LIBRARY_PATH="$d/deps/usr/lib/x86_64-linux-gnu"
"$tc" "$d/native/bundle_entry.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$src/bedrock.tower" --foundation "$src/foundation.tower" --emit llvm-optimized -o "$d/native/$out.ll" --depfile "$d/native/$out.d"
cd "$d/native"
opt -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_trap,tower_strict_float_binary,tower_strict_float_from_integer,tower_strict_float_to_integer "$(dirname "$tc")/share/tower/runtime-host-linux-x64.ll" -o runtime.bc
llc -relocation-model=pic -function-sections -data-sections -filetype=obj runtime.bc -o runtime.o
llc -relocation-model=pic -function-sections -data-sections -filetype=obj "$out.ll" -o "$out.o"
clang-19 -Wl,--gc-sections,--wrap=main,--defsym=__wrap_main=bundle_main,-Map,"$out.map" "$out.o" runtime.o "$d/refs/Tower shaders/lib/libSDL3.so.0" "$LD_LIBRARY_PATH/libvulkan.so.1" -lm -latomic -o "$out"
