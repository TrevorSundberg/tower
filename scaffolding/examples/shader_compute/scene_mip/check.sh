#!/usr/bin/env bash
# Build the installed guests, edit only the mip supplier and check one physical device.
set -euo pipefail
out=$(realpath -m "${1:?usage: check.sh NEW_DIR}")
here=$(cd "$(dirname "$0")" && pwd)
examples=$(dirname "$here")
root=$(realpath "$here/../../../..")
compiler=$(realpath -e "${TOWERC:?set TOWERC to the Linux development compiler}")
export TOWER_SHADER_RESOURCES=$(dirname "$compiler")/share/tower
scene=$examples/temporal_halo/scene_planes
mip=$examples/array_mip
mkdir "$out"
mkdir "$out"/{planes,reduction,scene,mip,supplier}
unpack() {
    local archive=$root/docs/evidence/$1
    printf '%s  %s\n' "$2" "$archive" | sha256sum --strict -c -
    tar -xf "$archive" -C "$out/$3"
    (cd "$out/$3" && sha256sum --strict --quiet -c SHA256SUMS)
}
unpack scene_planes_reuse_eac39c53.tar.gz bc668a4b244bce4d5ca71d9673d1d3d69756084e5c3f3e5436547d02db756947 planes
unpack array_mip_single_pass_0e838136.tar.gz 49135d6413b6284425d4d9234494dfd566b0166ecd908bdfbed85f929de70381 reduction
args=(TOWERC="$compiler" sources="$TOWER_SHADER_RESOURCES" TARGET=wasm32-unknown-unknown JOBS=1)
make -C "$out/scene" -f "$scene/Makefile" "${args[@]}" scene.wasm
cmp "$out/scene/scene.wasm" "$out/planes/guest/ordinary/scene.wasm"
cp "$mip"/{browser,reduce}.tower "$out/supplier/"
for phase in stock eighth; do
    if [[ $phase == eighth ]]; then sed -i 's/0\.25/0.125/' "$out/supplier/reduce.tower"; fi
    make -C "$out/mip" -f "$mip/Makefile" "${args[@]}" example="$out/supplier/" mip.wasm
    cmp "$out/mip/mip.wasm" "$out/reduction/editable/$phase/mip.wasm"
    cp "$out/mip/mip.wasm" "$out/$phase.wasm"
done
native=(--jobs 1 --target x86_64-pc-linux-gnu)
"$compiler" "$here/oracle.tower" --library "${native[@]}" -o "$out/oracle.o"
"$compiler" --link-executable "$out/oracle.o" "${native[@]}" --sysroot "${TOWER_SYSROOT:-/}" -o "$out/oracle"
cpu=$out/planes/accepted/cpu/ordinary
for phase in quarter eighth; do
    "$out/oracle" "$phase" < "$cpu/expected.bin" > "$out/$phase.bin"
done
"$out/oracle" quarter < "$cpu/initial.bin" > "$out/omitted.bin"
"$out/oracle" upload < "$cpu/initial.bin" > "$out/upload.bin"
node "$here/check_browser.mjs" "$out"
