#!/usr/bin/env bash
# Run from the repository root with the development driver and the shader SDK.
set -euo pipefail
out=$(realpath -m "${1:?usage: prepare_words.sh OUTPUT SHADER_SDK}")
sdk=$(realpath "${2:?missing shader SDK}")
driver=${TOWER_SHADER_COMPILER:-build/native_host/towerc}
tc=bootstrap/linux-x64/towerc
site=scaffolding/examples/shader_compute
flags=(--jobs 1 --target x86_64-pc-windows-msvc --foundation scaffolding/foundation.tower)

manifest=$site/webgpu/mix_word.shader.json
source_file=$(jq -er 'select(length == 1) | .[0] | select(.stage == "compute") | .source' "$manifest")
entry=$(jq -er '.[0].entry' "$manifest")
src=$site
for variant in stock edited restored; do
    folder=$out/$variant
    mkdir -p "$folder"
    if [[ $variant != stock ]]; then
        src=$folder/src
        mkdir -p "$src/webgpu"
        cp "$site/webgpu/main.tower" "$src/webgpu/"
        if [[ $variant == edited ]]; then
            sed 's/x \* 17/x * 19/' "$site/$source_file" > "$src/$source_file"
        else
            cp "$site/$source_file" "$src/"
        fi
    fi
    "$tc" "$src/webgpu/main.tower" "${flags[@]}" --emit object --depfile "$folder/words.obj.d" -o "$folder/words.obj"
    shader=$folder/mix_word.dxil
    "$driver" "$src/$source_file" "${flags[@]}" --emit shader --providers scaffolding/library/graphics/providers/catalog.tower \
        --api d3d12 --shader-tools "$sdk" --shader-stage compute --shader-asset "${source_file%.tower}" --entry "$entry" \
        --depfile "$shader.d" -o "$shader"
    pin=$(sha256sum "$shader.manifest" | cut -d' ' -f1)
    sed "s/@manifest_pin@/$pin/" scaffolding/tests/d3d12/word_sample.tower > "$folder/word_sample.tower"
    "$tc" "$folder/word_sample.tower" "${flags[@]}" --library --depfile "$folder/word_sample.obj.d" -o "$folder/word_sample.obj"
done
cmp "$out/stock/mix_word.dxil" "$out/restored/mix_word.dxil"
cmp "$out/stock/mix_word.dxil.manifest" "$out/restored/mix_word.dxil.manifest"
if cmp -s "$out/stock/mix_word.dxil" "$out/edited/mix_word.dxil"; then echo 'Word edit produced the stock package' >&2; exit 1; fi
