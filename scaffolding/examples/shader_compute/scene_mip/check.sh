#!/usr/bin/env bash
# Build the ordinary installed application, exercise supplier edits, then run WebGPU.
set -euo pipefail
out=$(realpath -m "${1:?usage: check.sh NEW_DIR}")
here=$(cd "$(dirname "$0")" && pwd)
examples=$(dirname "$here")
root=$(realpath "$here/../../../..")
compiler=$(realpath -e "${TOWERC:?set TOWERC to the Linux development compiler}")
export TOWER_SHADER_RESOURCES=$(dirname "$compiler")/share/tower
mkdir "$out"
mkdir -p "$out"/{reference,build,src/temporal_halo/scene_planes,src/temporal_halo/working,src/array_mip,src/scene_mip}
archive=$root/docs/evidence/scene_mip_5667ed65.tar.gz
printf '%s  %s\n' 6053146a4bcbd4312cf28d381101457068a49e2fb040ab36a23ad345f0d20f5f "$archive" | sha256sum --strict -c -
tar -xf "$archive" -C "$out/reference"
(cd "$out/reference" && sha256sum --strict --quiet -c SHA256SUMS)
pin=$out/reference/inputs
# Recompute the level-one packets from both frozen level-zero packets.
native=(--jobs 1 --target x86_64-pc-linux-gnu)
"$compiler" "$here/oracle.tower" --library "${native[@]}" -o "$out/oracle.o"
"$compiler" --link-executable "$out/oracle.o" "${native[@]}" --sysroot "${TOWER_SYSROOT:-/}" -o "$out/oracle"
for phase in quarter eighth; do
    "$out/oracle" "$phase" < "$pin/expected.bin" | cmp - "$pin/$phase.bin"
done
"$out/oracle" quarter < "$pin/initial.bin" | cmp - "$pin/omitted.bin"
"$out/oracle" upload < "$pin/initial.bin" | cmp - "$pin/upload.bin"

# Use the sealed JS-sequenced single guest on the comparison device.
prior=$root/docs/evidence/scene_mip_install_6ce46cc7.tar.gz
printf '%s  %s\n' 344de12fbb98dc586bb60ab1361a4a2173fe22b1b8849f331b5b1a8bb36a408e "$prior" | sha256sum --strict -c -
mkdir "$out/prior"
tar -xf "$prior" -C "$out/prior"
(cd "$out/prior" && sha256sum --strict --quiet -c SHA256SUMS)
args=(TOWERC="$compiler" sources="$TOWER_SHADER_RESOURCES" TARGET=wasm32-unknown-unknown JOBS=1)
halo=$examples/temporal_halo
scene=$halo/scene_planes
mip=$examples/array_mip
src=$out/src
cp "$here/"{browser,sequence}.tower "$src/scene_mip/"
cp "$mip/"{reduce,browser,installed_level}.tower "$src/array_mip/"
cp "$scene/"{scene_package,scene_record,neighborhood}.tower "$src/temporal_halo/scene_planes/"
cp "$halo/"{halo_address,fixture}.tower "$src/temporal_halo/"
cp "$halo/working/"{math,working_color}.tower "$src/temporal_halo/working/"
app=(make -C "$out/build" -f "$here/Makefile" "${args[@]}" example="$src/scene_mip/")
guest=$out/build/scene_mip.wasm
build() {
    "${app[@]}" --trace scene_mip.wasm
    "${app[@]}" -q scene_mip.wasm
    "${app[@]}" install DESTDIR="$out/install/$1"
    cmp "$guest" "$out/install/$1/scene_mip.wasm"
}
# The installed product must also build directly from the public entry.
make -C "$out/build" -f "$here/Makefile" "${args[@]}" scene_mip.wasm
cp "$out/build/scene_mip.wasm" "$out/original.wasm"
build stock
cmp "$out/original.wasm" "$out/install/stock/scene_mip.wasm"
scale=$src/array_mip/reduce.tower
depth=$src/temporal_halo/scene_planes/neighborhood.tower
for input in "$src/scene_mip/sequence.tower" "$scale" "$depth"; do
    grep -Fq "$input" "$guest.d" || { echo "Missing supplier in $guest.d: $input" >&2; exit 1; }
done
# Only change the shared recording decision in the relocated application.
sed -i 's/if include_scene {/if !include_scene {/' "$src/scene_mip/sequence.tower"
build without_scene
cp "$here/sequence.tower" "$src/scene_mip/"
build restored_sequence
cmp "$guest" "$out/original.wasm"
sed -i 's/0\.25/0.125/' "$scale"
build eighth
cp "$mip/reduce.tower" "$scale"
build reset
cmp "$out/install/stock/scene_mip.wasm" "$out/install/reset/scene_mip.wasm"
sed -i 's/image_binding(0, 740)/image_binding(2, 13)/;s/storage_image_binding(0, 21)/storage_image_binding(2, 9)/' "$scale"
build group
sed 's/@group(0) @binding(740)/@group(2) @binding(13)/;s/@group(0) @binding(21)/@group(2) @binding(9)/' \
    "$pin/stock.wgsl" > "$out/group.wgsl"
cp "$mip/reduce.tower" "$scale"
sed -i 's/second_image_binding(1, 164)/second_image_binding(1, 173)/' "$depth"
build depth
scene_pin=$root/docs/evidence/scene_planes_reuse_eac39c53.tar.gz
printf '%s  %s\n' bc668a4b244bce4d5ca71d9673d1d3d69756084e5c3f3e5436547d02db756947 "$scene_pin" | sha256sum --strict -c -
tar -xOf "$scene_pin" ./guest/edit/submitted.wgsl > "$out/depth.wgsl"
tar -xOf "$scene_pin" ./accepted/cpu/swap/expected.bin > "$out/swap.bin"
tar -xOf "$scene_pin" ./integration/physical/swap.bin | cmp - "$out/swap.bin"
tar -xOf "$scene_pin" ./accepted/cpu/swap/initial.bin | cmp - "$pin/initial.bin"
"$out/oracle" quarter < "$out/swap.bin" > "$out/swap-quarter.bin"
cp "$guest.d" "$out/depth.d"
(cd "$out/install/depth" && sha256sum *.wasm *.mjs) > "$out/depth-install.sha256"
sed -i 's/second_image_binding(1, 173)/second_image_binding(1, 100)/' "$depth"
if "${app[@]}" install DESTDIR="$out/install/depth" > "$out/collision.log" 2>&1; then echo 'Accepted colliding scene bindings' >&2; exit 1; fi
grep -F 'second sampled plane binding collides' "$out/collision.log"
cmp "$out/install/depth/scene_mip.wasm" "$guest"
cmp "$out/depth.d" "$guest.d"
(cd "$out/install/depth" && sha256sum --strict -c "$out/depth-install.sha256")
cp "$scene/neighborhood.tower" "$depth"
build restored
cmp "$out/install/stock/scene_mip.wasm" "$out/install/restored/scene_mip.wasm"
node "$here/check_browser.mjs" "$out"
