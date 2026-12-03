#!/usr/bin/env bash
set -euo pipefail
out=$(realpath -m "${1:?output directory}")
here=$(cd "$(dirname "$0")" && pwd)
halo=$(dirname "$here")
src=$out/source/scene_planes
mkdir -p "$src" "$out/source/working"
cp "$halo/halo_address.tower" "$out/source/"
cp "$halo/working/math.tower" "$out/source/working/"
cp "$here/select.tower" "$src/"
for variant in ordinary alternate border; do
    cp "$here/neighborhood.tower" "$src/"
    slot=164
    case $variant in
        alternate)
            slot=173
            sed -i -e 's/1, 164/1, 173/' -e 's/\bsource\b/radiance/g' -e 's/\bdepth\b/auxiliary/g' "$src/neighborhood.tower";;
        border) sed -i 's/gx \* GroupEdge + 1, gy \* GroupEdge + 1/gx * GroupEdge, gy * GroupEdge/' "$src/neighborhood.tower";;
    esac
    dir=$out/$variant
    bash "$halo/build.sh" "$dir" "$src/select.tower"
    cp "$src/neighborhood.tower" "$dir/"
    for ext in wgsl spv; do
        diff -u <(printf '%s\n' 'resource=sampled-2d-float,group1,binding100' \
            "resource=sampled-2d-float,group1,binding$slot" 'resource=storage-write-2d-rgba32float,group1,binding1') \
            <(grep '^resource=' "$dir/neighborhood.$ext.manifest")
    done
    test "$(grep -c OpImageFetch "$dir/neighborhood.spvasm")" = 2
    test "$(grep -c OpControlBarrier "$dir/neighborhood.spvasm")" = 1
done
for ext in wgsl spv; do
    opts=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then opts=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    module=$out/ordinary/neighborhood.$ext
    sha256sum "$module" "$module.manifest" > "$out/$ext.accepted"
    for refusal in missing duplicate same_input same_output; do
        cp "$here/neighborhood.tower" "$src/"
        case $refusal in
            missing) sed -i '/^\[second_image_binding/d' "$src/neighborhood.tower"; diagnostic='require image_binding, second_image_binding and storage_image_binding';;
            duplicate) sed -i '/^\[second_image_binding/p' "$src/neighborhood.tower"; diagnostic='Duplicate attribute type';;
            same_input) sed -i 's/1, 164/1, 100/' "$src/neighborhood.tower"; diagnostic='binding collides';;
            same_output) sed -i 's/1, 164/1, 1/' "$src/neighborhood.tower"; diagnostic='binding collides';;
        esac
        status=0
        "$TOWERC" "$src/select.tower" --foundation "$TOWER_SHADER_RESOURCES/foundation.tower" \
            --providers "$TOWER_SHADER_RESOURCES/library/graphics/providers/catalog.tower" --jobs 1 \
            --emit shader --shader-stage compute --symbol selected --shader-asset neighborhood --workgroup-size 8x8x1 \
            "${opts[@]}" -o "$module" > "$out/$refusal-$ext.log" 2>&1 || status=$?
        test "$status" = 1
        grep -F "$diagnostic" "$out/$refusal-$ext.log"
        sha256sum --quiet -c "$out/$ext.accepted"
    done
done
