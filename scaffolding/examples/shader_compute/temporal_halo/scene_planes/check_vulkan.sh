#!/usr/bin/env bash
# Rebuild the ordinary application in a private source copy across a binding edit.
set -euo pipefail
out=$(realpath -m "${1:?usage: check_vulkan.sh NEW_OUTPUT_DIR}")
here=$(cd "$(dirname "$0")" && pwd)
halo=$(dirname "$here")
sources=$(realpath "$halo/../../..")
mkdir "$out"
src=$out/source/scene_planes
mkdir -p "$src" "$out/source/working" "$out/build"
cp "$halo/"{halo_address,fixture}.tower "$out/source/"
cp "$halo/working/"{math,working_color}.tower "$out/source/working/"
cp "$here/"{vulkan,vulkan_scene,neighborhood,select}.tower "$src/"
native=(--target x86_64-pc-linux-gnu --jobs 1)
"$TOWERC" "$here/packet.tower" --library "${native[@]}" --foundation "$sources/foundation.tower" -o "$out/oracle.o"
"$TOWERC" --link-executable "$out/oracle.o" "${native[@]}" --sysroot "${TOWER_SYSROOT:-/}" -o "$out/oracle"
for mode in ordinary swap; do
    "$out/oracle" expected "$mode" > "$out/$mode.bin"
    "$out/oracle" host "$mode" > "$out/host-$mode.bin"
    cmp "$out/$mode.bin" "$out/host-$mode.bin"
done
"$out/oracle" initial ordinary > "$out/discard.bin"
(cd "$out" && sha256sum --strict -c - <<'PINS'
6a0c980430db983cad769ec2f3688acc530cd15237df6337c6ff99de7e18abaa  ordinary.bin
90147a575f8347ef50beb205a1ff0aeaf4c4caccca13db6d67992302bca5736e  swap.bin
1a5d3135b5bb2a8321601875979c6b0a421aca604c96bde2404e6fcf0b6d3512  discard.bin
PINS
)
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation VK_LAYER_VALIDATE_SYNC=1
export VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT
app=(make -C "$out/build" -f "$here/Makefile" "example=$src/" "sources=$sources")
run() {
    local phase=$1
    for variant in ordinary swap discard; do (
        mkdir "$out/$phase/$variant"; cd "$out/$phase/$variant"
        cp "$out/discard.bin" initial.bin
        unset SCENE_SWAP SCENE_DISCARD
        case $variant in swap) export SCENE_SWAP=1;; discard) export SCENE_DISCARD=1;; esac
        "$out/build/vulkan" > device.log 2>&1
        grep -F '(hardware)' device.log
        grep -Fx 'submitted=1' device.log
        grep -Fx 'fence=signaled' device.log
        if grep -Ei 'VUID-|validation warning|validation error|SYNC-HAZARD|failed to find layer' device.log; then exit 1; fi
        cmp "$out/$variant.bin" vulkan.bin
        sha256sum vulkan.bin
    ); done
}
build() {
    local phase=$1 slot=$2
    "${app[@]}" --trace vulkan
    "${app[@]}" -q vulkan
    grep -Fq "$src/neighborhood.tower" "$out/build/vulkan.d"
    TOWER_SHADER_RESOURCES=$sources bash "$halo/build.sh" "$out/$phase" "$src/select.tower"
    cp "$out/build/"vulkan{,.d} "$out/$phase/"
    objcopy --dump-section ".tower.spirv=$out/$phase/package.bin" "$out/build/vulkan" /dev/null
    local header
    read -r -a header < <(od -An -N16 -tu4 "$out/$phase/package.bin")
    [[ ${header[*]} == "1 100 $slot 1" ]] || { echo "Unexpected plane-pair coordinates: ${header[*]}" >&2; exit 1; }
    tail -c +17 "$out/$phase/package.bin" > "$out/$phase/resident.spv"
    cmp "$out/$phase/neighborhood.spv" "$out/$phase/resident.spv"
    run "$phase"
}
build stock 164
sed -i 's/second_image_binding(1, 164)/second_image_binding(1, 173)/' "$src/neighborhood.tower"
build edit 173
sed -i 's/second_image_binding(1, 173)/second_image_binding(1, 100)/' "$src/neighborhood.tower"
if "${app[@]}" vulkan > "$out/collision.log" 2>&1; then echo 'Accepted colliding scene bindings' >&2; exit 1; fi
grep -F 'second sampled plane binding collides' "$out/collision.log"
for file in vulkan vulkan.d; do cmp "$out/build/$file" "$out/edit/$file"; done
mkdir "$out/preserved"
run preserved
cp "$here/neighborhood.tower" "$src/"
build restored 164
cmp "$out/stock/vulkan" "$out/restored/vulkan"
