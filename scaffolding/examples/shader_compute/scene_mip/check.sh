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
mkdir -p "$out"/{reference,build,legacy/scene,legacy/mip,src/temporal_halo/scene_planes,src/temporal_halo/working,src/array_mip,src/scene_mip}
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

# Benchmark the accepted two-guest host at the exact source revision.
base=1e8a26d49944cfa522fcc609c1a0ebafb12ba9ed
old=scaffolding/examples/shader_compute
mkdir "$out/baseline"
previous() { git -C "$root" show "$base:$1" > "$out/baseline/$2"; }
previous "$old/scene_mip/webgpu.mjs" scene_mip.mjs
previous "$old/array_mip/webgpu.mjs" array_mip.mjs
previous "$old/temporal_halo/scene_planes/webgpu.mjs" scene_planes.mjs
for module in graphics-imports.mjs host-bytes.mjs; do previous "playground/src/$module" "$module"; done
args=(TOWERC="$compiler" sources="$TOWER_SHADER_RESOURCES" TARGET=wasm32-unknown-unknown JOBS=1)
halo=$examples/temporal_halo
scene=$halo/scene_planes
mip=$examples/array_mip
make -C "$out/legacy/scene" -f "$scene/Makefile" "${args[@]}" scene.wasm
make -C "$out/legacy/mip" -f "$mip/Makefile" "${args[@]}" mip.wasm
cmp "$out/legacy/scene/scene.wasm" "$pin/scene.wasm"
cmp "$out/legacy/mip/mip.wasm" "$pin/stock.wasm"

src=$out/src
cp "$here/browser.tower" "$src/scene_mip/"
cp "$mip/"{reduce,browser,installed_level}.tower "$src/array_mip/"
cp "$scene/"{scene_package,scene_record,neighborhood}.tower "$src/temporal_halo/scene_planes/"
cp "$halo/halo_address.tower" "$src/temporal_halo/"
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
for input in "$scale" "$depth"; do
    grep -Fq "$input" "$guest.d" || { echo "Missing supplier in $guest.d: $input" >&2; exit 1; }
done
sed -i 's/0\.25/0.125/' "$scale"
build eighth
cp "$mip/reduce.tower" "$scale"
build reset
cmp "$out/install/stock/scene_mip.wasm" "$out/install/reset/scene_mip.wasm"
sed -i 's/second_image_binding(1, 164)/second_image_binding(1, 173)/' "$depth"
build depth
scene_pin=$root/docs/evidence/scene_planes_reuse_eac39c53.tar.gz
printf '%s  %s\n' bc668a4b244bce4d5ca71d9673d1d3d69756084e5c3f3e5436547d02db756947 "$scene_pin" | sha256sum --strict -c -
tar -xOf "$scene_pin" ./guest/edit/submitted.wgsl > "$out/depth.wgsl"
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
