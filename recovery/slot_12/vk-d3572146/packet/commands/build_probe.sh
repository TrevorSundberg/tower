#!/usr/bin/env bash
set -euxo pipefail
source /tmp/tower12/env
p=$(cd "$(dirname "$0")/.." && pwd)
d=/var/tmp/vk-d3572146/out/probe
mkdir -p "$d"
src=scaffolding/library/graphics/vulkan
cp "$src"/*.tower "$p"/diagnostic/{command_probe,probe_main}.tower "$d/"
# Use the identical validation/instance/device setup and destruction order.
sed -e '/^import tower;/a import command_probe;' \
    -e 's/fn readback_validated(index: u32, messages: u32\*, dst: ReadbackDestination\*)/fn probe_validated(index: u32, messages: u32*, mode: u8*, count: u32, sync: bool)/' \
    -e '/    var instance: VkInstanceHandle\*;/i\    if !sync { info.pNext = bits(void*, \&debug); }' \
    -e 's/    puts("backend=Vulkan requested_api=.*$/    puts("VK_LAYER_KHRONOS_validation");/' \
    -e 's/    return vk_readback_clear(\&ctx, dst);/    for (var i: u32 = 0; i < count; i++) {\n        if !command_probe(\&ctx, mode) { return false; }\n        readback_number("completed iteration", i + 1);\n    }\n    return true;/' \
    "$src/readback_validation.tower" > "$d/probe_validation.tower"
{
    echo "import readback_clear;"
    sed -n "/^import /p; /^fn vk_readback_clear(/,/^    if !vk_record_clear(/p" "$src/readback_clear.tower" | sed "s/^fn vk_readback_clear(/fn record_without_submit(/"
    echo "    puts(\"recorded clear and copy; zero submits\"); return true;"
    echo "}"
} > "$d/record_probe.tower"
b=/tmp/tower12/build
sys=/tmp/tower12/sysroot/usr/lib/x86_64-linux-gnu
rt=/tmp/tower12/sysroot/usr/lib/llvm-19/lib/clang/19/lib/linux
bootstrap/linux-x64/towerc "$d/probe_main.tower" --library --jobs 1 --emit llvm -o "$d/probe.ll"
"$b/instrument" address "$d/probe.ll" "$d/address.ll"
llc-19 -relocation-model=pic -filetype=obj "$d/address.ll" -o "$d/address.o"
x86_64-linux-gnu-ld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 "$sys/Scrt1.o" "$sys/crti.o" "$d/address.o" "$b/runtime-address.o" "$rt/libclang_rt.asan-x86_64.so" "$sys/libvulkan.so.1" "$sys/libatomic.so.1" "$sys/libgcc_s.so.1" "$sys/libc.so.6" "$sys/crtn.o" -Map="$d/address.map" -o "$d/probe"
