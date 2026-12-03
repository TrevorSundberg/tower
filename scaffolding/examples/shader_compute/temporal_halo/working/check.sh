#!/usr/bin/env bash
set -euo pipefail
out=$(realpath -m "${1:?output directory}")
here=$(cd "$(dirname "$0")" && pwd)
halo=$(dirname "$here")
src=$out/source/working
mkdir -p "$src"
cp "$halo/halo_address.tower" "$out/source/"
cp "$halo/select.tower" "$src/"
for variant in working color_edit helper_edit; do
    cp "$here"/{neighborhood,math,working_color}.tower "$src/"
    case $variant in
        color_edit) sed -i 's/r \* 0.5 - b \* 0.5/b * 0.5 - r * 0.5/' "$src/working_color.tower" ;;
        helper_edit) sed -i 's/return y \* 10;/return y * 0;/' "$src/math.tower" ;;
    esac
    dir=$out/$variant
    bash "$halo/build.sh" "$dir" "$src/select.tower"
    (cd "$dir" && "${NAGA:-naga}" neighborhood.wgsl)
    grep -q OpFDiv "$dir/neighborhood.spvasm"
    grep -q OpPhi "$dir/neighborhood.spvasm"
    test "$(grep -c OpControlBarrier "$dir/neighborhood.spvasm")" = 1
    test "$(grep -c NoContraction "$dir/neighborhood.spvasm")" = "$(grep -Ec ' = OpF(Add|Sub|Mul|Div) ' "$dir/neighborhood.spvasm")"
    cp "$src"/{neighborhood,math,working_color}.tower "$dir"
    if [[ $variant != working ]]; then
        for ext in wgsl spv; do
            if cmp -s "$dir/neighborhood.$ext" "$out/working/neighborhood.$ext"; then echo "unchanged $variant $ext" >&2; exit 1; fi
        done
    fi
done

# Isolate checks for the original scale expressions on the stock stage.
for expr in 'src.r * 0.25' 'src.r + src.g' 'src.r / 2.0'; do
    sed "s@plane_load_zero(source, sx, sy, \&tile.texels\[lane\]);@var src: Texel4; plane_load_zero(source, sx, sy, \&src); src.r = src.g; texel_scale(\&src, $expr, \&tile.texels[lane]);@" \
        "$halo/neighborhood.tower" > "$src/neighborhood.tower"
    bash "$halo/build.sh" "$out/scale" "$src/select.tower"
    (cd "$out/scale" && "${NAGA:-naga}" neighborhood.wgsl)
done

# Refusals must leave both artifacts from the previous successful request.
for ext in wgsl spv; do
    args=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then args=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    module=$out/scale/neighborhood.$ext
    cp "$module" "$module.good"
    cp "$module.manifest" "$module.manifest.good"
    for refusal in recursion divisor; do
        cp "$here"/{neighborhood,math,working_color}.tower "$src/"
        if [[ $refusal == recursion ]]; then
            sed -i 's/return y \* 10;/return row(y);/' "$src/math.tower"
            diagnostic='recursive workgroup image helper'
        else
            sed -i 's/pixel % width/pixel % lane/' "$src/neighborhood.tower"
            diagnostic='workgroup image quotient or remainder requires'
        fi
        if "$TOWERC" "$src/select.tower" --foundation "$TOWER_SHADER_RESOURCES/foundation.tower" \
            --providers "$TOWER_SHADER_RESOURCES/library/graphics/providers/catalog.tower" --jobs 1 --emit shader \
            --shader-stage compute --symbol selected --shader-asset neighborhood --workgroup-size 8x8x1 \
            "${args[@]}" -o "$module" > "$out/$refusal-$ext.log" 2>&1; then
            echo "unexpectedly accepted $refusal for $ext" >&2; exit 1
        fi
        grep -F "$diagnostic" "$out/$refusal-$ext.log"
        cmp "$module" "$module.good"
        cmp "$module.manifest" "$module.manifest.good"
    done
done
