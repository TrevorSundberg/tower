#!/usr/bin/env bash
# Run with a relocated TOWERC, TOWER_SHADER_RESOURCES and SPIRV-Tools SDK.
set -euo pipefail
out=$(realpath -m "${1:?new output directory}")
halo=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$out/case"
cp "$halo/select.tower" "$out/case/"
stage=$out/case/neighborhood.tower
sed 's/    plane_store(destination, x, y, \&tile.texels\[best\]);/    var picked: f32_4 = tile.texels[best];\n    picked.r = picked.r * 0.5;\n    plane_store(destination, x, y, \&picked);/' "$halo/neighborhood.tower" > "$out/multiply.tower"
sed -e '/^extern fn tower_workgroup/i extern fn expf(x: f32): f32;' -e 's/picked.r \* 0.5/expf(picked.r)/' "$out/multiply.tower" > "$out/exp.tower"
for variant in multiply exp defined; do
    case $variant in
        defined) sed 's/extern fn expf(x: f32): f32;/fn expf(x: f32): f32 { return x * 0.5; }/' "$out/exp.tower" > "$stage";;
        *) cp "$out/$variant.tower" "$stage";;
    esac
    bash "$halo/build.sh" "$out/$variant" "$out/case/select.tower"
done
for ext in wgsl spv; do
    cmp "$out/multiply/neighborhood.$ext" "$out/defined/neighborhood.$ext"
done
(cd "$out/multiply" && sha256sum --strict -c <<'HASH'
060962c11f7b4a88710bdc4d745350bc7418702d1db72bf02acd76e809ed18cc  neighborhood.wgsl
b49dc442aeb279afda1b5945f7546a33d0450c5625494f970a4d1a68407224e0  neighborhood.spv
HASH
)
grep -E 'let .* = exp\(' "$out/exp/neighborhood.wgsl"
grep -E 'OpExtInst %float .* Exp ' "$out/exp/neighborhood.spvasm"
cp "$out/exp.tower" "$stage"
"$TOWERC" "$stage" --foundation "$TOWER_SHADER_RESOURCES/foundation.tower" --library --emit llvm-optimized --jobs 1 --target x86_64-pc-linux-gnu -o "$out/host.ll"
grep -E 'call float @expf\(' "$out/host.ll"
for ext in spv wgsl; do
    module=$out/exp/neighborhood.$ext
    sha256sum "$module" "$module.manifest" > "$out/$ext.sha256"
    options=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then options=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    for control in unrelated arity parameter result tile divergent; do
        case $control in
            unrelated) edit='s/expf/unknown_math/g';;
            arity) edit='s/expf(x: f32)/expf(x: f32, y: f32)/;s/expf(picked.r)/expf(picked.r, picked.g)/';;
            parameter) edit='s/expf(x: f32)/expf(x: u32)/;s/expf(picked.r)/expf(best)/';;
            result) edit='s/expf(x: f32): f32/expf(x: f32): u32/;s/picked.r = expf(picked.r);/best = expf(picked.r);/';;
            tile) edit='s/extern fn expf(x: f32): f32;/fn read_tile(tile: Halo*, at: u32, result: f32_4*): void { *result = tile.texels[at]; }/;s/var picked: f32_4 = tile.texels\[best\];/var picked: f32_4;/;s/picked.r = expf(picked.r);/read_tile(tile, best, \&picked);/';;
            divergent) edit='s/^    tower_workgroup_barrier_v1(tile);/    if lane < 36 { tower_workgroup_barrier_v1(tile); }/';;
        esac
        sed "$edit" "$out/exp.tower" > "$stage"
        status=0
        "$TOWERC" "$out/case/select.tower" --foundation "$TOWER_SHADER_RESOURCES/foundation.tower" \
            --providers "$TOWER_SHADER_RESOURCES/library/graphics/providers/catalog.tower" --jobs 1 --emit shader \
            --shader-stage compute --symbol selected --shader-asset neighborhood --workgroup-size 8x8x1 "${options[@]}" \
            -o "$module" > "$out/$control.$ext.log" 2>&1 || status=$?
        [[ $status == 1 ]]
        grep -E 'unsupported external scalar|scalar f32 parameters|expected a direct defined image helper|unsupported image helper parameter|workgroup barrier must be unconditional' "$out/$control.$ext.log"
        sha256sum --quiet -c "$out/$ext.sha256"
    done
done
