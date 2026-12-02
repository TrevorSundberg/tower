#!/usr/bin/env bash
# Run from the repository root with the development driver and the shader SDK.
set -euo pipefail
out=$(realpath -m "${1:?usage: prepare_words.sh OUTPUT SHADER_SDK}")
sdk=$(realpath "${2:?missing shader SDK}")
driver=${TOWER_SHADER_COMPILER:-build/native_host/towerc}
tc=bootstrap/linux-x64/towerc
site=scaffolding/examples/shader_compute
flags=(--jobs 1 --target x86_64-pc-windows-msvc --foundation scaffolding/foundation.tower)

word_provider() {
    local folder=$1 shader=$2 indexed=$3 group=$4 binding=$5 pin
    pin=$(sha256sum "$shader.manifest" | cut -d' ' -f1)
    sed -e "s/@manifest_pin@/$pin/" -e "s/@indexed@/$indexed/" -e "s/@group@/$group/" -e "s/@binding@/$binding/" \
        scaffolding/tests/d3d12/word_sample.tower > "$folder/word_sample.tower"
    "$tc" "$folder/word_sample.tower" "${flags[@]}" --library --depfile "$folder/word_sample.obj.d" -o "$folder/word_sample.obj"
}

# Keep the portable command batch alongside the prepared native guest objects.
install -Dm644 "$site/webgpu/word_batch.tower" "$out/$site/webgpu/word_batch.tower"
source_file=transforms.tower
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
        --api d3d12 --shader-tools "$sdk" --shader-stage compute --shader-asset "${source_file%.tower}" --entry mix_word \
        --depfile "$shader.d" -o "$shader"
    word_provider "$folder" "$shader" false 0 0
done
cmp "$out/stock/mix_word.dxil" "$out/restored/mix_word.dxil"
cmp "$out/stock/mix_word.dxil.manifest" "$out/restored/mix_word.dxil.manifest"
if cmp -s "$out/stock/mix_word.dxil" "$out/edited/mix_word.dxil"; then echo 'Word edit produced the stock package' >&2; exit 1; fi

stock_group=3
stock_binding=23
for coordinate in "${stock_group}_${stock_binding}" 1_7; do
    group=${coordinate%_*}
    binding=${coordinate#*_}
    folder=$out/$coordinate
    mkdir -p "$folder"
    shader=$folder/words.dxil
    "$driver" "$site/indexed/static/select.tower" "${flags[@]}" --emit shader --providers scaffolding/library/graphics/providers/catalog.tower \
        --api d3d12 --shader-tools "$sdk" --shader-stage compute --shader-asset words --symbol selected_words \
        --indexed-storage "$group:$binding" --depfile "$shader.d" -o "$shader"
    LD_LIBRARY_PATH="$sdk/lib" "$sdk/bin/dxc" -dumpbin "$shader" > "$folder/reflection.txt"
    grep -E "UAV +byte +r/w +U0 +u${binding},space${group} +1$" "$folder/reflection.txt"
    word_provider "$folder" "$shader" true "$group" "$binding"
    for packet in a b; do
        src=$folder/$packet
        mkdir -p "$src"
        cp "$site/indexed/words.tower" "$src/"
        sed -e "s/pipeline, $stock_group, $stock_binding, storage/pipeline, $group, $binding, storage/" \
            "$site/indexed/main.tower" > "$src/main.tower"
        if [[ $packet == b ]]; then sed -i 's/4294967280/305419896/' "$src/main.tower"; fi
        "$tc" "$src/main.tower" "${flags[@]}" --emit object --depfile "$folder/$packet.obj.d" -o "$folder/$packet.obj"
    done
done
cmp "$site/indexed/main.tower" "$out/${stock_group}_${stock_binding}/a/main.tower"

# Vary one guest coordinate while keeping its package, provider and input fixed.
folder=$out/${stock_group}_${stock_binding}
for field in group register; do
    group=$stock_group
    binding=$stock_binding
    if [[ $field == group ]]; then group=1; else binding=7; fi
    sed "s/pipeline, $stock_group, $stock_binding, storage/pipeline, $group, $binding, storage/" \
        "$site/indexed/main.tower" > "$folder/a/wrong_$field.tower"
    "$tc" "$folder/a/wrong_$field.tower" "${flags[@]}" --emit object --depfile "$folder/wrong_$field.obj.d" -o "$folder/wrong_$field.obj"
done
