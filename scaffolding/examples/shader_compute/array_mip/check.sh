#!/usr/bin/env bash
# Inspect actual products, then exercise edit, rejection and restoration at the package boundary.
set -euo pipefail
out=$(realpath "${1:?built output}")
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "$here/../../..")
copy=$(mktemp -d)
trap 'rm -rf -- "$copy"' EXIT
cp "$here"/{reduce,select}.tower "$copy/"
resources=$src
emit() {
    local ext=$1
    local target=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then target=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    "$TOWERC" "$copy/select.tower" --foundation "$resources/foundation.tower" --providers "$resources/library/graphics/providers/catalog.tower" \
      --jobs 4 --emit shader --shader-stage compute --symbol selected --shader-asset array_mip --workgroup-size 8x8x1 \
      "${target[@]}" -o "$out/check.$ext"
}
expect_count() {
    local hits
    hits=$(grep -cE "$2" "$3" || test $? = 1)
    if [[ $hits != "$1" ]]; then echo "$3: expected $1 /$2/, found $hits" >&2; exit 1; fi
}
asm="$out/reduce.spvasm"
wgsl="$out/reduce.wgsl"
expect_count 4 'OpImageFetch .* Lod %uint_0$' "$asm"
expect_count 3 'OpFAdd' "$asm"
expect_count 1 'OpVectorTimesScalar' "$asm"
expect_count 4 'NoContraction' "$asm"
expect_count 0 "OpAccessChain" "$asm"
expect_count 1 'OpImageWrite' "$asm"
expect_count 2 'OpImageQuerySize' "$asm"
expect_count 0 'OpTypeSampler|FPFastMathMode' "$asm"
expect_count 4 'textureLoad\(.*, 0\);$' "$wgsl"
last_load=$(grep -n 'textureLoad(' "$wgsl" | tail -1 | cut -d: -f1)
sed -n "$last_load,\$p" "$wgsl" > "$copy/reduction.wgsl"
expect_count 3 '^let .* = v[0-9]+ \+ v[0-9]+;' "$copy/reduction.wgsl"
expect_count 1 '^let .* = v[0-9]+ \* v[0-9]+;' "$copy/reduction.wgsl"
expect_count 1 'textureStore\(' "$wgsl"
expect_count 2 'textureDimensions\(' "$wgsl"
expect_count 0 'sampler' "$wgsl"
expect_count 0 '^v[0-9]+\[[0-3]\] = ' "$wgsl"
for ext in spv wgsl; do
    cp "$here"/{reduce,select}.tower "$copy/"
    emit "$ext"
    cmp "$out/check.$ext" "$out/reduce.$ext"
    cmp "$out/check.$ext.manifest" "$out/reduce.$ext.manifest"
    # Resolve all four spellings before comparing the actual module and ABI.
    sed -i -e '/^import tower;/a import library.float_vectors as floats;' \
        -e 's/var tr: fv.f32_4;/var tr: floats.f32_4;/' -e 's/var bl: fv.f32_4;/var bl: Texel4;/' \
        -e 's/var br: fv.f32_4;/var br: floats.vec(f32, 4);/' "$copy/reduce.tower"
    emit "$ext"
    cmp "$out/check.$ext" "$out/reduce.$ext"
    cmp "$out/check.$ext.manifest" "$out/reduce.$ext.manifest"
    cp "$here/reduce.tower" "$copy/"
    for negative in collision wrong_type lookalike; do
        if [[ $negative == collision ]]; then
            sed -i 's/(0, 21)/(0, 740)/' "$copy/reduce.tower"
            pattern='sampled and storage array bindings collide'
        elif [[ $negative == wrong_type ]]; then
            sed -i 's/array_load_zero(source/array_load_zero(destination/' "$copy/reduce.tower"
            pattern='SampledFloat2DArray'
        else
            sed -i -e '/^import library.graphics.storage_image;/a struct Lookalike { r: f32; g: f32; b: f32; a: f32; }' \
                -e 's/var tl: fv.f32_4;/var tl: Lookalike;/' "$copy/reduce.tower"
            pattern='got Lookalike*'
        fi
        if emit "$ext" > "$out/$negative-$ext.log" 2>&1; then echo "accepted $negative" >&2; exit 1; fi
        grep -F "$pattern" "$out/$negative-$ext.log"
        cmp "$out/check.$ext" "$out/reduce.$ext"
        cmp "$out/check.$ext.manifest" "$out/reduce.$ext.manifest"
        cp "$here/reduce.tower" "$copy/"
    done
    sed -i -e 's/(0, 740)/(1, 13)/' -e 's/(0, 21)/(2, 9)/' -e 's/fn reduce(/fn downsample(/' "$copy/reduce.tower"
    sed -i 's/kernel.reduce/kernel.downsample/' "$copy/select.tower"
    emit "$ext"
    grep -Fx 'entry=downsample' "$out/check.$ext.manifest"
    grep -Fx 'resource=sampled-2d-array-float,group1,binding13' "$out/check.$ext.manifest"
    grep -Fx 'resource=storage-write-2d-array-rgba32float,group2,binding9' "$out/check.$ext.manifest"
    if [[ $ext == spv ]]; then
        "$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/check.spv"
        "$SDK/bin/spirv-cross" "$out/check.spv" --reflect > "$out/relocated.json"
        jq -e '(.separate_images | length == 1) and (.images | length == 1) and
            (.separate_images[0] | .set == 1 and .binding == 13 and .type == "texture2DArray") and
            (.images[0] | .set == 2 and .binding == 9 and .writeonly and .format == "rgba32f")' "$out/relocated.json"
    else
        grep -F '@group(1) @binding(13)' "$out/check.wgsl"
        grep -F '@group(2) @binding(9)' "$out/check.wgsl"
    fi
    cp "$here"/{reduce,select}.tower "$copy/"
    emit "$ext"
    cmp "$out/check.$ext" "$out/reduce.$ext"
    cmp "$out/check.$ext.manifest" "$out/reduce.$ext.manifest"
done

# Edit the canonical producer in an isolated resource root. A cross-lane
# read needs scalar emission. An out-of-range lane must retain that product.
resources="$copy/resources"
mkdir "$resources"
cp -R "$src/library" "$src"/{tower,bedrock,foundation,foundation_syntax,types}.tower "$resources/"
library="$resources/library/float_vectors.tower"
for ext in spv wgsl; do
    sed 's/input\[i\] \* scale/input[0] * scale/' "$src/library/float_vectors.tower" > "$library"
    emit "$ext"
    if cmp -s "$out/check.$ext" "$out/reduce.$ext"; then echo "Ignored edited scale" >&2; exit 1; fi
    if [[ $ext == spv ]]; then
        "$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/check.spv"
        "$SDK/bin/spirv-dis" "$out/check.spv" -o "$copy/edited.asm"
        expect_count 0 'OpVectorTimesScalar' "$copy/edited.asm"
        expect_count 4 'OpFMul %float' "$copy/edited.asm"
    fi
    sha256sum "$out/check.$ext" "$out/check.$ext.manifest" > "$copy/accepted"
    sed -i 's/input\[0\]/input[4]/' "$library"
    if emit "$ext" > "$out/index-$ext.log" 2>&1; then echo "Accepted lane 4 of RGBA" >&2; exit 1; fi
    grep -F 'float vector index exceeds its lane count' "$out/index-$ext.log"
    sha256sum --strict --quiet -c "$copy/accepted"
    sed 's/i++) { output\[i\] = input/i += 2) { output[i] = input/' "$src/library/float_vectors.tower" > "$library"
    if emit "$ext" > "$out/step-$ext.log" 2>&1; then echo "Ignored changed induction step" >&2; exit 1; fi
    grep -F 'image lane loop requires a zero-based unit step' "$out/step-$ext.log"
    sha256sum --strict --quiet -c "$copy/accepted"
    cp "$src/library/float_vectors.tower" "$library"
    emit "$ext"
    cmp "$out/check.$ext" "$out/reduce.$ext"
    cmp "$out/check.$ext.manifest" "$out/reduce.$ext.manifest"
done
