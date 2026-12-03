#!/usr/bin/env bash
# Replay on the adapter qualified by the 6334bc7e packet.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
src=$(realpath "$here/../../..")
out=$(realpath -m "${1:?new working directory}")
ref=$(realpath "${2:?739a4b93 SDK reference directory}")
prior=
if [[ -n ${3:-} ]]; then prior=$(realpath "$3"); fi
mkdir "$out"
cd "$out"
mkdir -p source/shader_package/history_lut source/shader_fragment build stock shifted link
app="$out/source/shader_package/history_lut"
triangle="$out/source/shader_fragment/triangle.tower"
cp "$here/../../shader_fragment/triangle.tower" "$triangle"
gzip -dc "$here/native_import_check/6334bc7e.rgba32f.gz" > sealed.rgba32f
echo '4a9f8c6a755588707b6340d15a83da09e0a8e0240db40f07e0d178b0b021fe1a  sealed.rgba32f' | sha256sum -c -
cp "$here"/{Makefile,native_readback.tower,native_present.tower,native_blocks.tower,logc.tower} "$app/"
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
    make -C build -f "$app/Makefile" src="$src" TOWERC="$tc" SDK="$SDK" CC="${CC:-clang}" \
        SYSROOT="${TOWER_SYSROOT:-/}" LOADER="$out/link/libvulkan.so.1" MATH_LIBRARY="$out/link/libm.so.6" "$@" native_readback
}
emit() {
    "$tc" "$1" "${common[@]}" "${provider[@]}" --emit shader --shader-stage "$2" \
        --entry "$3" --shader-asset camera -o "$4"
    "$SDK/bin/spirv-val" --target-env vulkan1.1 "$4"
}
"$tc" "$here/native_import_check/observe.tower" "${common[@]}" --library --emit llvm-optimized -o observe.ll
echo '{ global: vkCreateShaderModule; local: *; };' > exports.map
"${CC:-clang}" --sysroot="${TOWER_SYSROOT:-/}" -O2 -ffunction-sections -fdata-sections -fPIC -shared \
    -Wl,-z,defs,--gc-sections,--version-script,exports.map,--defsym,vkCreateShaderModule=observe_module \
    observe.ll "$runtime" -o observe.so

run() (
    cd "$1"
    install -m755 ../build/native_readback .
    ls -A > "../$1.install"
    [[ $(cat "../$1.install") == native_readback ]] || { echo "Unexpected files in $1 install" >&2; exit 1; }
    unset VERTEX_SIZE VERTEX_SHA NATIVE_LUT_CONTROL PRESENT_SIZE PRESENT_SHA OTHER_SIZE OTHER_SHA
    if [[ $1 == alternate ]]; then export NATIVE_LUT_CONTROL=alternate; fi
    VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation VK_LOADER_DEBUG=layer LD_PRELOAD="$out/observe.so" \
        ./native_readback >device.log 2>&1 || { cat device.log >&2; exit 1; }
    grep -Fx 'device_uuid=b19c442c295158d9dda54afd59491e5c' device.log
    grep -Fx '620.73.04' device.log
    grep -Fx 'fence=signaled' device.log
    grep -F 'Insert instance layer "VK_LAYER_KHRONOS_validation"' device.log
    if grep -Ei 'Validation (Error|Warning)|VUID-' device.log; then exit 1; fi
    cmp vertex.submitted "../$2"
    cmp fragment.submitted "../$3"
    sha256sum vertex.submitted fragment.submitted native_readback native.rgba32f
)

make_app
make_app -q
emit "$triangle" vertex vertex vertex.spv
cmp vertex.spv "$ref/vertex.spv"
emit "$app/native_present.tower" fragment present stock.spv
# The published SDK predates the stock-order w2 correction.
echo '689a8791bf63167e770d1c0b88e35753feab976f669b2946726271221a37d9fc  stock.spv' | sha256sum -c -
run stock vertex.spv stock.spv
tr ' ' '\n' < build/native_readback.d | grep -Fx "$triangle"
sed -i 's/position.x = (index \& 1) \* 4 - 1;/position.x = (index \& 1) * 4;/' "$triangle"
if make_app -q; then echo 'Missing rebuild after vertex edit' >&2; exit 1; else [[ $? == 1 ]]; fi
make_app
make_app -q
cp "$triangle" shifted.tower
emit "$triangle" vertex vertex shifted.spv
if cmp -s shifted.spv vertex.spv; then echo 'Expected different vertex code' >&2; exit 1; fi
run shifted shifted.spv stock.spv
"$tc" "$here/native_import_check/shifted_reference.tower" "${common[@]}" --cc "${CC:-clang}" --sysroot "${TOWER_SYSROOT:-/}" -o shifted_reference
./shifted_reference
cmp shifted.expected shifted/native.rgba32f
cp "$here/../../shader_fragment/triangle.tower" "$triangle"
make_app
make_app -q
cmp stock/native_readback build/native_readback
for input in "$app/native_blocks.tower" "$app/logc.tower" "$out/link/libvulkan.so.1" "$out/link/libm.so.6" "$runtime"; do
    tr ' ' '\n' < build/native_readback.d | grep -Fx "$input"
    touch "$input"
    if make_app -q; then echo "Missing rebuild for $input" >&2; exit 1; else [[ $? == 1 ]]; fi
    make_app
    make_app -q
    cmp stock/native_readback build/native_readback
done
sed -i 's/sample_combined_volume_zero(volume, 6/sample_combined_volume_zero(volume, 2/' "$app/native_present.tower"
make_app
make_app -q
emit "$app/native_present.tower" fragment present alternate.spv
echo '776507b66b68039fe48a391a612c7c1a9d51563d58686c4c68d24cbea674a82a  alternate.spv' | sha256sum -c -
if [[ -n $prior ]]; then
    cmp vertex.spv "$prior/vertex.submitted"
    if ! cmp -s alternate.spv "$prior/fragment.submitted"; then
        cmp "$ref/other.spv" "$prior/fragment.submitted"
        cat stock/native.rgba32f "$prior/native.rgba32f" | cmp - sealed.rgba32f
        echo 'Saved alternate uses the historical SDK fragment. Running the corrected fragment.'
        prior=
    fi
fi
if [[ -z $prior ]]; then
    mkdir alternate
    run alternate vertex.spv alternate.spv
    prior=alternate
fi
cat stock/native.rgba32f "$prior/native.rgba32f" | cmp - sealed.rgba32f

cp "$here/native_present.tower" "$app/"
make_app
make_app -q
cmp stock/native_readback build/native_readback
cp build/native_readback.d restored.d
sed -i 's/combined_volume_binding(0, 6/combined_volume_binding(1, 6/' "$app/native_present.tower"
if make_app >collision.log 2>&1; then echo 'Accepted descriptor collision' >&2; exit 1; fi
grep -F 'bindings collide' collision.log
cmp stock/native_readback build/native_readback
cmp restored.d build/native_readback.d
cp "$here/native_present.tower" "$app/"
make_app
make_app -q
cmp stock/native_readback build/native_readback

sed -i 's/gpu_fragment(native_present.present)/gpu_vertex(native_present.present)/' "$app/native_readback.tower"
if make_app >wrong-stage.log 2>&1; then echo 'Accepted fragment as vertex' >&2; exit 1; fi
grep -F 'Vulkan vertex shader entry present:' wrong-stage.log
cmp stock/native_readback build/native_readback
cmp restored.d build/native_readback.d
cp "$here/native_readback.tower" "$app/"
make_app
make_app -q
cmp stock/native_readback build/native_readback
cmp restored.d build/native_readback.d
