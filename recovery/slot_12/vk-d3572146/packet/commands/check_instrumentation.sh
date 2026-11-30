#!/usr/bin/env bash
set -euxo pipefail
source /tmp/tower12/env
b=/tmp/tower12/build
sdk=/tmp/tower12/sysroot
lib="$sdk/usr/lib/x86_64-linux-gnu"
src=scaffolding/library/graphics/vulkan/readback_fixture.tower
runtime=bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll
bootstrap/linux-x64/towerc scaffolding/tools/instrument_llvm.tower --library -o "$b/instrument.o"
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_reallocate,tower_print,tower_trap "$runtime" -o "$b/tools-runtime.bc"
llc-19 -relocation-model=pic -filetype=obj "$b/tools-runtime.bc" -o "$b/tools-runtime.o"
bootstrap/linux-x64/towerc --link-executable "$b/instrument.o" --link "$b/tools-runtime.o" --link "$lib/libLLVM.so.19.1" --sysroot "$sdk" -o "$b/instrument"
cp /tmp/tower12/final/runtime.bc "$b/san-runtime.bc"
bootstrap/linux-x64/towerc "$src" --library --jobs 1 --emit llvm -o "$b/fixture.ll"
for mode in address thread; do
    "$b/instrument" "$mode" "$b/fixture.ll" "$b/$mode.ll"
done
