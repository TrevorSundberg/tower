#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "$here/../../..")
out=$(realpath -m "${1:?new output directory}")
mkdir "$out"
cd "$out"
mkdir -p app/shader_fragment app/shader_package/history_lut
cp "$here/../../shader_fragment/triangle.tower" app/shader_fragment/
cp "$here"/{native_readback,native_blocks,logc}.tower app/shader_package/history_lut/
app=$out/app/shader_package/history_lut
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation VK_LOADER_DEBUG=layer

build() {
    make -f "$here/Makefile" here="$app/" src="$src" TOWERC="${TOWERC:?Linux compiler}" SDK="${SDK:?tools prefix}" \
        CC="${CC:-clang}" SYSROOT="${TOWER_SYSROOT:-/}" LOADER="${VULKAN_LOADER:?}" MATH_LIBRARY="${MATH_LIBRARY:?}" native_readback
}
run() (
    mkdir "$1"
    cd "$1"
    unset NATIVE_LUT_CONTROL
    if [[ -n $2 ]]; then export NATIVE_LUT_CONTROL=$2; fi
    status=0
    ../native_readback >device.log 2>&1 || status=$?
    grep -F 'Insert instance layer "VK_LAYER_KHRONOS_validation"' device.log
    grep -Fx 'fence=signaled' device.log
    if grep -Ei 'Validation (Error|Warning)|VUID-' device.log; then exit 1; fi
    if [[ ${3:-} == reject ]]; then
        [[ $status == 1 ]] && grep -F 'pixel mismatch' device.log || { cat device.log >&2; exit 1; }
    elif (( status != 0 )); then cat device.log >&2; exit "$status"; fi
)
cp "$here/native_present.tower" "$app/"
build
run stock ''
run asymmetric asymmetric
sed 's/(volume, 6,/(volume, 2,/g' "$here/native_present.tower" > "$app/native_present.tower"
build
run alternate alternate
run second second
gzip -dc "$here/native_import_check/6334bc7e.rgba32f.gz" > sealed.rgba32f
echo '4a9f8c6a755588707b6340d15a83da09e0a8e0240db40f07e0d178b0b021fe1a  sealed.rgba32f' | sha256sum -c -
cat stock/native.rgba32f alternate/native.rgba32f | cmp - sealed.rgba32f
cp "$here/native_extent_rgb.tower" "$app/native_present.tower"
build
run dimensions dimensions

# Only the query changes. The asymmetric ramp stays bound and sampled at 6.
for fault in fixed_size wrong_element swapped_axes; do
    case "$fault" in
        fixed_size) edit='s/combined_volume_extent(volume, 6, [012])/32.0/g' ;;
        wrong_element) edit='s/combined_volume_extent(volume, 6,/combined_volume_extent(volume, 2,/g' ;;
        swapped_axes) edit='/combined_volume_extent/s/, 0))/, 2))/; /grade_channel(b,/s/, 2))/, 0))/' ;;
    esac
    sed "$edit" "$here/native_present.tower" > "$app/native_present.tower"
    build
    run "$fault" asymmetric reject
done
