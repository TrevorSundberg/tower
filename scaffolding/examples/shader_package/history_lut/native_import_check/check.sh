#!/usr/bin/env bash
# Replay on the adapter qualified by the 6334bc7e packet.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
src=$(realpath "$here/../../..")
out=$(realpath -m "${1:?new working directory}")
ref=$(realpath "${2:?739a4b93 SDK reference directory}")
mkdir "$out"
cd "$out"
mkdir source build stock alternate link
gzip -dc "$here/native_import_check/6334bc7e.rgba32f.gz" > sealed.rgba32f
echo '4a9f8c6a755588707b6340d15a83da09e0a8e0240db40f07e0d178b0b021fe1a  sealed.rgba32f' | sha256sum -c -
cp "$here"/{Makefile,native_readback.tower,native_present.tower,native_blocks.tower,logc.tower} source/
# Private linker inputs allow timestamp checks without touching the installed SDK.
mkdir -p compiler/share
cp "$TOWERC" compiler/towerc
cp -aL "${TOWERC%/*}/share/tower" compiler/share/
tc="$out/compiler/towerc"
runtime="${tc%/*}/share/tower/runtime-host-linux-x64.ll"
cp -L "${VULKAN_LOADER:?}" link/libvulkan.so.1
cp -L "${MATH_LIBRARY:?}" link/libm.so.6
common=(--foundation "$src/foundation.tower" --jobs 1 --target x86_64-pc-linux-gnu)
provider=(--providers "$src/library/graphics/providers/catalog.tower" --api vulkan --shader-tools "${SDK:?}")
make_app() {
    make -C build -f "$out/source/Makefile" src="$src" TOWERC="$tc" SDK="$SDK" CC="${CC:-clang}" \
        SYSROOT="${TOWER_SYSROOT:-/}" LOADER="$out/link/libvulkan.so.1" MATH_LIBRARY="$out/link/libm.so.6" "$@" native_readback
}
emit() {
    "$tc" "$out/source/native_present.tower" "${common[@]}" "${provider[@]}" --emit shader --shader-stage fragment \
        --entry present --shader-asset camera -o "$1"
}
"$tc" "$here/native_import_check/observe.tower" "${common[@]}" --library --emit llvm-optimized -o observe.ll
echo '{ global: vkCreateShaderModule; local: *; };' > exports.map
"${CC:-clang}" --sysroot="${TOWER_SYSROOT:-/}" -O2 -ffunction-sections -fdata-sections -fPIC -shared \
    -Wl,-z,defs,--gc-sections,--version-script,exports.map,--defsym,vkCreateShaderModule=observe_module \
    observe.ll "$runtime" -o observe.so

run() (
    cd "$1"
    install -m755 ../build/native_readback .
    cp "$ref/vertex.spv" .
    VERTEX_SIZE=$(wc -c < vertex.spv)
    VERTEX_SHA=$(sed -n 's/^sha256=//p' "$ref/vertex.spv.manifest")
    export VERTEX_SIZE VERTEX_SHA
    unset NATIVE_LUT_CONTROL PRESENT_SIZE PRESENT_SHA OTHER_SIZE OTHER_SHA
    if [[ $1 == alternate ]]; then export NATIVE_LUT_CONTROL=alternate; fi
    VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation VK_LOADER_DEBUG=layer LD_PRELOAD="$out/observe.so" \
        ./native_readback >device.log 2>&1 || { cat device.log >&2; exit 1; }
    grep -Fx 'fence=signaled' device.log
    grep -F 'Insert instance layer "VK_LAYER_KHRONOS_validation"' device.log
    if grep -Ei 'Validation (Error|Warning)|VUID-' device.log; then exit 1; fi
    cmp vertex.submitted vertex.spv
    cmp fragment.submitted "../$1.spv"
    sha256sum fragment.submitted native_readback native.rgba32f
)

make_app
make_app -q
emit stock.spv
cmp stock.spv "$ref/present.spv"
run stock
for input in "$out/source/native_blocks.tower" "$out/source/logc.tower" "$out/link/libvulkan.so.1" "$out/link/libm.so.6" "$runtime"; do
    tr ' ' '\n' < build/native_readback.d | grep -Fx "$input"
    touch "$input"
    if make_app -q; then echo "Missing rebuild for $input" >&2; exit 1; else [[ $? == 1 ]]; fi
    make_app
    make_app -q
    cmp stock/native_readback build/native_readback
done
sed -i 's/sample_combined_volume_zero(volume, 6/sample_combined_volume_zero(volume, 2/' source/native_present.tower
make_app
make_app -q
emit alternate.spv
cmp alternate.spv "$ref/other.spv"
run alternate
cat stock/native.rgba32f alternate/native.rgba32f | cmp - sealed.rgba32f

cp "$here/native_present.tower" source/
make_app
make_app -q
cmp stock/native_readback build/native_readback
cp build/native_readback.d restored.d
sed -i 's/combined_volume_binding(0, 6/combined_volume_binding(1, 6/' source/native_present.tower
if make_app >collision.log 2>&1; then echo 'Accepted descriptor collision' >&2; exit 1; fi
grep -F 'bindings collide' collision.log
cmp stock/native_readback build/native_readback
cmp restored.d build/native_readback.d
cp "$here/native_present.tower" source/
make_app
make_app -q
cmp stock/native_readback build/native_readback
