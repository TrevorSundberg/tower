#!/usr/bin/env bash
# Exercise import edits in a disposable copy and leave the source checkout intact.
set -euo pipefail
out=$(realpath "${1:?built output}")
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "$here/../../..")
copy=$(mktemp -d)
trap 'rm -rf -- "$copy"' EXIT
cp "$here"/{present,logc}.tower "$copy/"
emit() {
    local ext=$1 name=$2 entry=${3:-present}
    local target=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then target=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    "$TOWERC" "$copy/present.tower" --foundation "$src/foundation.tower" --providers "$src/library/graphics/providers/catalog.tower" --jobs 1 --emit shader "${target[@]}" --shader-stage fragment --entry "$entry" --shader-asset present -o "$out/$name.$ext"
}
sed -i 's/return (bounded .*;/return bounded;/' "$copy/logc.tower"
"$TOWERC" "$copy/logc.tower" --foundation "$src/foundation.tower" --target wasm32-unknown-unknown --jobs 1 -o "$out/edit.wasm"
for ext in spv wgsl; do
    emit "$ext" edit
    if cmp -s "$out/edit.$ext" "$out/present.$ext"; then echo "helper edit did not change $ext" >&2; exit 1; fi
done
cp "$here/logc.tower" "$copy/"
for ext in spv wgsl; do
    emit "$ext" restored
    cmp "$out/present.$ext" "$out/restored.$ext"
    cmp "$out/present.$ext.manifest" "$out/restored.$ext.manifest"
done
sed -i -e 's/(1, 4)/(2, 11)/' -e 's/(0, 298)/(1, 17)/' -e 's/(0, 806)/(1, 3)/' -e 's/fn present(/fn transform(/' "$copy/present.tower"
for ext in spv wgsl; do emit "$ext" moved transform; done
sed -i 's/(2, 11)/(1, 17)/' "$copy/present.tower"
for ext in spv wgsl; do
    if emit "$ext" moved transform > "$out/collision-$ext.log" 2>&1; then echo 'accepted colliding bindings' >&2; exit 1; fi
    grep -F 'read-only storage binding collides' "$out/collision-$ext.log"
done
for name in edit moved; do
    "$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/$name.spv"
    "$SDK/bin/spirv-dis" "$out/$name.spv" -o "$out/$name.spvasm"
done
for spec in 'present 1 4 0 298 0 806' 'moved 2 11 1 17 1 3'; do
    read -r name hs hb vs vb ss sb <<< "$spec"
    "$SDK/bin/spirv-cross" "$out/$name.spv" --reflect > "$out/$name.reflect.json"
    jq -e --argjson sets "[$hs,$hb,$vs,$vb,$ss,$sb]" '
      .entryPoints == [{"name":"main","mode":"frag"}] and
      (.images | length) == 1 and (.separate_images | length) == 1 and (.separate_samplers | length) == 1 and
      .images[0].readonly and .images[0].format == "rgba16f" and .images[0].type == "image2D" and
      .separate_images[0].type == "texture3D" and .separate_samplers[0].type == "sampler" and
      [.images[0].set,.images[0].binding,.separate_images[0].set,.separate_images[0].binding,
       .separate_samplers[0].set,.separate_samplers[0].binding] == $sets' "$out/$name.reflect.json"
    grep -F "@group($hs) @binding($hb) var storage_main: texture_storage_2d<rgba16float, read>" "$out/$name.wgsl"
    grep -F "@group($vs) @binding($vb) var image_main: texture_3d<f32>" "$out/$name.wgsl"
    grep -F "@group($ss) @binding($sb) var sampler_main: sampler" "$out/$name.wgsl"
done
