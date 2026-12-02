#!/usr/bin/env bash
# Check the stock shader first and leave it available for device runs.
set -euo pipefail
out=$(realpath -m "${1:?output directory}")
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "${TOWER_SHADER_RESOURCES:-$here/../../..}")
bash "$here/build.sh" "$out"
asm="$out/neighborhood.spvasm"
for builtin in GlobalInvocationId LocalInvocationId WorkgroupId LocalInvocationIndex; do grep -F "BuiltIn $builtin" "$asm"; done
grep -F 'OpTypeArray %v4float %uint_100' "$asm"
grep -E 'OpVariable .* Workgroup$' "$asm"
grep -F 'OpControlBarrier %uint_2 %uint_2 %uint_264' "$asm"
test "$(grep -c OpControlBarrier "$asm")" = 1
grep -m1 -F 'OpSelectionMerge' "$asm"
test "$(grep -c OpFOrdGreaterThan "$asm")" = 9
test "$(grep -c workgroupBarrier "$out/neighborhood.wgsl")" = 1

scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
cp "$here/select.tower" "$scratch/"
for target in spv wgsl; do
    opts=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK")
    if [[ $target == wgsl ]]; then opts=(--target wasm32-unknown-unknown --webidl); fi
    compile() {
        "$TOWERC" "$scratch/select.tower" --foundation "$src/foundation.tower" \
            --providers "$src/library/graphics/providers/catalog.tower" --jobs 1 --emit shader --shader-stage compute \
            --workgroup-size 8x8x1 --symbol selected --shader-asset neighborhood "${opts[@]}" -o "$scratch/out.$target"
    }
    # Keep dispatch width fixed while changing the allocation. Exercise a
    # private texel passed through the same operations as the shared elements.
    sed -e 's/Texel4\[TileCount\]/Texel4[TileCount + 7]/' \
        -e 's/plane_load_zero(source, sx, sy, \&tile.texels\[lane\]);/var fetched: Texel4; plane_load_zero(source, sx, sy, \&fetched); texel_scale(\&fetched, 1.0, \&tile.texels[lane]);/' \
        "$here/neighborhood.tower" > "$scratch/neighborhood.tower"
    compile
    if [[ $target == spv ]]; then
        "$SDK/bin/spirv-val" --target-env vulkan1.1 "$scratch/out.spv"
        "$SDK/bin/spirv-dis" "$scratch/out.spv" -o "$scratch/resized.s"
        grep -F 'OpTypeArray %v4float %uint_107' "$scratch/resized.s"
        grep -E 'OpVariable %_ptr_Function_v4float Function' "$scratch/resized.s"
    else
        grep -F 'array<vec4<f32>, 107>' "$scratch/out.wgsl"
        cp "$scratch/out.wgsl" "$out/resized.wgsl"
    fi
    sed 's/\.a > tile/.a >= tile/g' "$here/neighborhood.tower" > "$scratch/neighborhood.tower"
    compile
    if cmp -s "$scratch/out.$target" "$out/neighborhood.$target"; then echo "unchanged comparison edit" >&2; exit 1; fi
    cp "$scratch/out.$target" "$out/edited.$target"
    cp "$scratch/out.$target.manifest" "$out/edited.$target.manifest"
    for control in divergent bypass loop; do
        case "$control" in
            divergent) change='s/tower_workgroup_barrier_v1(tile);/if lane < 36 { tower_workgroup_barrier_v1(tile); }/' ;;
            bypass) change='s/tower_workgroup_barrier_v1(tile);/if lane < 36 { return; } tower_workgroup_barrier_v1(tile);/' ;;
            loop) change='s/tower_workgroup_barrier_v1(tile);/while lane < 36 { if lane < 12 { break; } tower_workgroup_barrier_v1(tile); break; }/' ;;
        esac
        sed "$change" "$here/neighborhood.tower" > "$scratch/neighborhood.tower"
        if compile > "$out/$control-$target.log" 2>&1; then echo "accepted $control" >&2; exit 1; fi
        grep -E 'workgroup barrier must be unconditional|workgroup image control flow supports structured if and return' "$out/$control-$target.log"
        cmp "$out/edited.$target" "$scratch/out.$target"
        cmp "$out/edited.$target.manifest" "$scratch/out.$target.manifest"
    done
    cp "$here/neighborhood.tower" "$scratch/"
    compile
    cmp "$out/neighborhood.$target" "$scratch/out.$target"
    cmp "$out/neighborhood.$target.manifest" "$scratch/out.$target.manifest"
done
"$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/edited.spv"
