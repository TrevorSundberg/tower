#!/usr/bin/env bash
# Build the independent oracle and exercise one installed application across edits.
set -euo pipefail
out=$(realpath -m "${1:?usage: check_guest.sh NEW_OUTPUT_DIR}")
here=$(cd "$(dirname "$0")" && pwd)
halo=$(dirname "$here")
root=$(realpath "$here/../../../../..")
compiler=$(realpath -e "${TOWERC:?path to clean Linux compiler}")
kit=$(dirname "$compiler")
res=$kit/share/tower
mkdir "$out"
src=$out/source/scene_planes
mkdir -p "$src" "$out/source/working" "$out/build" "$out/pin"
cp "$halo/halo_address.tower" "$out/source/"
cp "$halo/working/"{math,working_color}.tower "$out/source/working/"
cp "$here/"{browser,standalone_module,scene_package,scene_record,neighborhood,select}.tower "$src/"
pin=$root/distributions/tower-scene-planes-d9ac76da-linux-x64.tar.gz
printf '%s  %s\n' af927c8eb70c9232e2b54ff68254a127e96497d89e1bb0cf56f2cffeb31f7d7a "$pin" | sha256sum --strict -c -
tar -xzf "$pin" -C "$out/pin" ./SHA256SUMS ./products/{ordinary,swap}/{initial,expected}.bin
(cd "$out/pin" && grep -E '  \./products/(ordinary|swap)/(initial|expected)\.bin$' SHA256SUMS > packets.sha256 &&
    test "$(wc -l < packets.sha256)" = 4 && sha256sum --strict -c packets.sha256)
native=(--target x86_64-pc-linux-gnu --jobs 1)
"$compiler" "$here/packet.tower" --library "${native[@]}" --foundation "$res/foundation.tower" -o "$out/oracle.o"
"$compiler" --link-executable "$out/oracle.o" "${native[@]}" --sysroot "${TOWER_SYSROOT:-/}" -o "$out/oracle"
for variant in ordinary swap; do
    mkdir -p "$out/cases/$variant"
    for mode in initial expected; do
        packet="$out/cases/$variant/$mode.bin"
        "$out/oracle" "$mode" "$variant" > "$packet"
        cmp "$packet" "$out/pin/products/$variant/$mode.bin"
    done
done
cmp "$out/cases/"{ordinary,swap}/initial.bin
app=(make -C "$out/build" -f "$here/Makefile" "example=$src/" "sources=$res" "TOWERC=$compiler" JOBS=1)
check() {
    local phase=$1 slot=$2
    "${app[@]}" --trace scene.wasm
    "${app[@]}" -q scene.wasm
    grep -Fq "$src/neighborhood.tower" "$out/build/scene.wasm.d"
    "$compiler" "$src/select.tower" --foundation "$res/foundation.tower" --providers "$res/library/graphics/providers/catalog.tower" \
        --jobs 1 --target wasm32-unknown-unknown --webidl --emit shader --shader-stage compute --symbol selected \
        --shader-asset neighborhood --workgroup-size 8x8x1 -o "$out/$phase.wgsl"
    node "$here/check_browser.mjs" "$out/build/scene.wasm" "$out/cases" "$out/$phase.wgsl" "$out/$phase" "$slot"
    cp "$out/build/"scene.wasm{,.d} "$out/$phase/"
}
check ordinary 164
sed -i -e 's/second_image_binding(1, 164)/second_image_binding(1, 173)/' \
    -e 's/\bsource\b/radiance/g' -e 's/\bdepth\b/auxiliary/g' "$src/neighborhood.tower"
check edit 173
refuse() {
    local name=$1 expected=$2
    if "${app[@]}" scene.wasm > "$out/$name.log" 2>&1; then echo "Accepted invalid $name edit" >&2; exit 1; fi
    grep -F "$expected" "$out/$name.log"
    for file in scene.wasm scene.wasm.d; do cmp "$out/build/$file" "$out/edit/$file"; done
}
for edit in collision missing split; do
    cp "$here/neighborhood.tower" "$src/"
    case $edit in
        collision) sed -i 's/second_image_binding(1, 164)/second_image_binding(1, 100)/' "$src/neighborhood.tower"
            refuse "$edit" 'second sampled plane binding collides';;
        missing) sed -i '/^\[second_image_binding/d' "$src/neighborhood.tower"
            refuse "$edit" 'two sampled planes require';;
        split) sed -i 's/second_image_binding(1, 164)/second_image_binding(0, 164)/' "$src/neighborhood.tower"
            refuse "$edit" 'Plane pair recorder requires';;
    esac
done
node "$here/check_browser.mjs" "$out/build/scene.wasm" "$out/cases" "$out/edit.wgsl" "$out/preserved" 173
cp "$here/neighborhood.tower" "$src/"
check restored 164
cmp "$out/ordinary/scene.wasm" "$out/restored/scene.wasm"
cmp "$out/ordinary.wgsl" "$out/restored.wgsl"
