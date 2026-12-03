#!/usr/bin/env bash
# Build from the complete checked bf381984 kit, its source tree and Debian 12 SDK.
set -euxo pipefail
here=$(cd "$(dirname "$0")" && pwd)
if [[ $# != 4 ]]; then echo "usage: build.sh KIT_DIR SCAFFOLDING_DIR DEBIAN_SDK_ROOT NEW_BUILD_DIR" >&2; exit 2; fi
kit=$(realpath "$1")
sources=$(realpath "$2")
debs=$(realpath "$3")
mkdir "$4"
out=$(realpath "$4")
app=$sources/examples/shader_compute/allocation
cp "$app"/{packet,allocate}.tower "$here/control.tower" "$out/"
cd "$out"
: "${TOWER_SYSROOT:?Debian development sysroot}" "${TOWER_LLVM_ROOT:?LLVM 19}" "${SDK:?SPIR-V tools SDK}"
api=$debs/usr/lib/x86_64-linux-gnu
rt=$debs/usr/lib/llvm-19/lib/clang/19/lib/linux
export PATH=$TOWER_LLVM_ROOT/bin:$TOWER_SYSROOT/usr/bin:$SDK/bin:$PATH
export LD_LIBRARY_PATH=$rt:$api:${LD_LIBRARY_PATH:-}
native=(--library --target x86_64-pc-linux-gnu --jobs 1 --foundation "$sources/foundation.tower")
cc=(clang --sysroot="$TOWER_SYSROOT")
link=("${cc[@]}" -nostdlib -no-pie -Wl,--gc-sections,--no-as-needed,-rpath-link,/lib/x86_64-linux-gnu,-rpath-link,"$TOWER_SYSROOT/usr/lib/x86_64-linux-gnu" "$TOWER_SYSROOT/usr/lib/x86_64-linux-gnu/crt1.o")
system_libs=(/lib/x86_64-linux-gnu/{libc.so.6,libm.so.6,libgcc_s.so.1})
"${cc[@]}" -O2 -ffunction-sections -fdata-sections -c "$kit/share/tower/runtime-host-linux-x64.ll" -o runtime.o
objcopy --localize-symbol main runtime.o
"$kit/towerc" "$sources/tools/instrument_llvm.tower" "${native[@]}" -o instrument.o
"${link[@]}" instrument.o runtime.o "$TOWER_LLVM_ROOT/lib/libLLVM.so.19.1" "${system_libs[@]}" -o instrument
"$kit/towerc" control.tower "${native[@]}" --emit llvm-optimized -o sdk.ll
"${cc[@]}" -I"$debs/usr/include" -Wall -Wextra -Werror -fsanitize=address -fno-omit-frame-pointer -g -c "$here/device.c" -o device.o
"$kit/towerc" "$app/native.tower" "${native[@]}" --emit llvm-optimized --providers "$sources/library/graphics/providers/catalog.tower" --shader-tools "$SDK" --api vulkan -o app.ll
for arm in sdk app; do
    ./instrument address "$arm.ll" "$arm.asan.ll"
    "${cc[@]}" -c -ffunction-sections -fdata-sections "$arm.asan.ll" -o "$arm.o"
    extra=()
    if [[ $arm == sdk ]]; then extra=(device.o); fi
    "${link[@]}" -Wl,-Map,"$arm.map" "$rt/libclang_rt.asan-x86_64.so" "$arm.o" "${extra[@]}" runtime.o \
        "$api/libvulkan.so.1" "$api/libatomic.so.1" "$api/libVkLayer_khronos_validation.so" "${system_libs[@]}" -o "$arm"
done
