#!/usr/bin/env bash
# Compile the last valid constant slot, then reject the adjacent read and write.
set -euo pipefail
out=$(realpath -m "${1:?new output directory}")
here=$(cd "$(dirname "$0")" && pwd)
halo=$(dirname "$here")
mkdir -p "$out/case"
cp "$here/select.tower" "$out/case/"
stage=$out/case/neighborhood.tower
sed 's/var tap: f32_4 = tile.texels\[at\]/var tap: f32_4 = tile.texels[TileSize - 1]/' "$here/neighborhood.tower" > "$stage"
bash "$halo/build.sh" "$out/last" "$out/case/select.tower"
sed 's/var tap: f32_4 = tile.texels\[at\]/var pos = TileSize; pos = at; var tap: f32_4 = tile.texels[pos]/' "$here/neighborhood.tower" > "$stage"
bash "$halo/build.sh" "$out/reassigned" "$out/case/select.tower"
for ext in spv wgsl; do
    opts=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then opts=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    module=$out/last/neighborhood.$ext
    sha256sum "$module" "$module.manifest" > "$out/$ext.sha256"
    for access in read write; do
        if [[ $access == read ]]; then sed 's/var tap: f32_4 = tile.texels\[at\]/var tap: f32_4 = tile.texels[TileSize]/' "$here/neighborhood.tower" > "$stage"
        else sed 's/tile.texels\[slot\] = source/tile.texels[TileSize] = source/' "$here/neighborhood.tower" > "$stage"; fi
        status=0
        "$TOWERC" "$out/case/select.tower" --foundation "$TOWER_SHADER_RESOURCES/foundation.tower" \
            --providers "$TOWER_SHADER_RESOURCES/library/graphics/providers/catalog.tower" --jobs 1 \
            --emit shader --shader-stage compute --symbol selected --shader-asset neighborhood --workgroup-size 8x8x1 \
            "${opts[@]}" -o "$module" > "$out/$access-$ext.log" 2>&1 || status=$?
        [[ $status == 1 ]]
        grep -F 'constant workgroup index exceeds the declared tile' "$out/$access-$ext.log"
        sha256sum --quiet -c "$out/$ext.sha256"
    done
done
