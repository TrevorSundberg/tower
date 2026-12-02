#!/usr/bin/env bash
# Run from one completed native build directory.
set -euo pipefail
build=$PWD
run=$(mktemp -d "$build/check.XXXXXXXX")
objcopy --dump-section ".tower.spirv=$run/linked.spv" linked /dev/null
cmp words.spv "$run/linked.spv"
"${SDK:-/usr}/bin/spirv-val" --target-env vulkan1.1 "$run/linked.spv"
cd "$run"
mkdir app
cd app
cp "$build/linked" .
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
cd ..
layout=$(cat "$build/storage.layout")
sed 's/^stage=compute$/stage=vertex/' "$build/words.spv.manifest" > wrong-stage
other=3:23
if [[ $layout == 3:23 ]]; then other=1:7; fi
head -c -4 "$build/words.spv" > short.spv
refuse() {
    local status=0
    INDEXED_STORAGE="${3:-$layout}" NATIVE_ELF=1 ARTIFACT="$1" MANIFEST="$2" OUTPUT=rejected.tower \
        "$build/embed" > refused.log || status=$?
    test "$status" = 1
    grep -Fx 'incompatible indexed shader receipt or bytes' refused.log
    test ! -e rejected.tower
}
refuse "$build/words.spv" wrong-stage
refuse "$build/words.spv" "$build/words.spv.manifest" "$other"
refuse short.spv "$build/words.spv.manifest"
