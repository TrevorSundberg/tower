#!/usr/bin/env bash
set -euxo pipefail
source /tmp/tower12/env
w=/var/tmp/vk-d3572146
p=$w/packet
b=/tmp/tower12/build
d=$w/out/minimal
mkdir -p "$d"
sys=/tmp/tower12/sysroot/usr/lib/x86_64-linux-gnu
rt=/tmp/tower12/sysroot/usr/lib/llvm-19/lib/clang/19/lib/linux
bootstrap/linux-x64/towerc scaffolding/library/graphics/vulkan/readback_layer_probe.tower --library --jobs 1 --emit llvm -o "$d/probe.ll"
"$b/instrument" address "$d/probe.ll" "$d/address.ll"
llc-19 -relocation-model=pic -filetype=obj "$d/address.ll" -o "$d/probe.o"
x86_64-linux-gnu-ld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 "$sys/Scrt1.o" "$sys/crti.o" "$d/probe.o" "$b/runtime-address.o" "$rt/libclang_rt.asan-x86_64.so" "$sys/libvulkan.so.1" "$sys/libatomic.so.1" "$sys/libgcc_s.so.1" "$sys/libc.so.6" "$sys/crtn.o" -Map="$d/probe.map" -o "$d/probe"
export LD_LIBRARY_PATH="$rt:$LD_LIBRARY_PATH"
for mode in pool allocate; do
    want=0
    if [ "$mode" = allocate ]; then want=1; fi
    bash "$p/commands/capture.sh" "$p/logs/minimal-$mode" "$want" env \
        LD_PRELOAD="$rt/libclang_rt.asan-x86_64.so:$sys/libVkLayer_khronos_validation.so" \
        ASAN_SYMBOLIZER_PATH=/tmp/tower12/sysroot/usr/bin/llvm-symbolizer-19 \
        ASAN_OPTIONS=halt_on_error=1:detect_leaks=1:fast_unwind_on_malloc=0:malloc_context_size=12 \
        "$d/probe" "$mode"
done
