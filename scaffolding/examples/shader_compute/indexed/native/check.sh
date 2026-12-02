#!/usr/bin/env bash
# Run from one completed native build directory.
set -euo pipefail
build=$PWD
run=$(mktemp -d "$build/check.XXXXXXXX")
objcopy --dump-section ".tower.spirv=$run/linked.spv" "$1" /dev/null
echo "$2  $run/linked.spv" | sha256sum -c -
"${SDK:-/usr}/bin/spirv-val" --target-env vulkan1.1 "$run/linked.spv"
cd "$run"
mkdir app
cd app
cp "$build/$1" linked
for packet in a b; do
    ./linked "$packet" > "$packet.log"
    grep -Fx 'compute fence signaled' "$packet.log"
    grep -Fx 'validation_warnings_errors=0' "$packet.log"
    mv readback.bin "$packet.gpu"
done
sha256sum -c <<'SUMS'
42109dece82f475fa1dd6d34fc120b201409f4be7a2c9f9ca36d0954814906d9  a.gpu
888bcc640485c6b0f5f18f88b0c6decec2ad4a1b4403534da9c291a04a2a4b6e  b.gpu
SUMS
