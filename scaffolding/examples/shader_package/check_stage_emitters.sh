#!/usr/bin/env bash
# Compare a single built driver to the two extracted, retained review packets.
set -euo pipefail
src=$(cd "$(dirname "$0")/../.." && pwd)
tc=$(realpath "${TOWERC:?combined Linux development compiler}")
sdk=$(realpath "${SDK:?SPIRV-Tools prefix}")
fire=$(realpath "${PR11:?extracted PR 11 evidence}")
color=$(realpath "${PR44:?extracted PR 44 evidence}")
out=$(realpath -m "${OUT:?new directory for compiler products}")
(cd "$fire" && sha256sum --quiet -c SHA256SUMS)
(cd "$color" && sha256sum --quiet -c SHA256SUMS)
mkdir "$out"
export PATH="$sdk/bin:$PATH"
# Change the authored fragment in a private import root. Both selectors and
# their imports keep the same module identities in the original and edit.
cp -R "$src" "$out/scaffolding"
src="$out/scaffolding"
examples="$src/examples"
selectors="$examples/shader_package/color"
indirect="$examples/shader_indirect"
common=(--jobs "${JOBS:-1}" --foundation "$src/foundation.tower")
package=(--providers "$src/library/graphics/providers/catalog.tower" --emit shader)

emit() {
    local source=$1 stage=$2 selection=$3 entry=$4 product=$5
    local target=(--target wasm32-unknown-unknown --webidl)
    if [[ $product == *.spv ]]; then
        target=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$sdk")
    fi
    "$tc" "$source" "${common[@]}" "${package[@]}" --shader-asset "$stage" --shader-stage "$stage" \
        "$selection" "$entry" "${target[@]}" -o "$product"
}

compare() {
    cmp "$1" "$2"
    cmp "$1.manifest" "$2.manifest"
    if [[ $1 == *.spv ]]; then spirv-val --target-env vulkan1.1 "$1"; fi
    sha256sum "$1" "$1.manifest"
}

reject() {
    local stage=$1 source=$2 entry=$3 ext=$4 ref=$5
    local log="$entry-$ext.log"
    # Seed a destination and receipt so a partial publish is also observable.
    local good="original/$stage.$ext"
    cp "$good" "refused.$ext"
    cp "$good.manifest" "refused.$ext.manifest"
    if emit "$source" "$stage" --entry "$entry" "refused.$ext" >"$log" 2>&1; then
        echo "Unexpected acceptance of $entry for $ext" >&2; exit 1
    fi
    # Ignore the checkout root while checking file, line, column and reason.
    diff <(sed 's|.*/||' "$ref") <(sed 's|.*/||' "$log")
    cmp "$good" "refused.$ext"
    cmp "$good.manifest" "refused.$ext.manifest"
    cat "$log"
}

cd "$out"
for variant in original edited; do
    mkdir "$variant"
    if [[ $variant == edited ]]; then
        cp "$color/proof/edited-products/columns.tower" "$selectors/columns.tower"
    fi
    for ext in wgsl spv; do
        for stage in vertex fragment; do
            product="$variant/$stage.$ext"
            emit "$selectors/select_$stage.tower" "$stage" --symbol "selected_$stage" "$product"
            compare "$product" "$color/proof/$variant-products/$stage.$ext"
        done
    done
done

for variant in stock edit; do
    mkdir "$variant"
    source="$indirect/shaders/fire_vertex.tower"
    if [[ $variant == edit ]]; then source="$fire/installed/edit/vertex.tower"; fi
    for ext in wgsl spv; do
        emit "$source" vertex --entry fire_vertex "$variant/vertex.$ext"
        emit "$indirect/shaders/location_fragment.tower" fragment --entry pixel "$variant/fragment.$ext"
        for stage in vertex fragment; do
            compare "$variant/$stage.$ext" "$fire/installed/$variant/$stage.$ext"
        done
    done
    # The two reactor captures requested "main" while the package requests "vs".
    # Compare the entire flipped vertex after changing just those identifiers.
    sed -e 's/Output_vs/Output_main/g' -e 's/fn vs(/fn main(/' "$variant/vertex.wgsl" >"$variant/browser-entry.wgsl"
    for backend in llvm cross; do
        cmp "$variant/browser-entry.wgsl" "$fire/installed/$variant/$backend-flip.wgsl"
    done
done

for ext in wgsl spv; do
    emit "$indirect/shaders/location_vertex.tower" vertex --entry vertex "legacy.$ext"
    compare "legacy.$ext" "$fire/installed/legacy.$ext"
    for entry in mixed nonliteral quotient_zero remainder_zero subnormal conditional_store; do
        reject vertex "$indirect/clip/controls.tower" "$entry" "$ext" "$fire/installed/$entry-$ext.log"
    done
    for entry in missing_alpha lookalike; do
        reject fragment "$selectors/rejected.tower" "$entry" "$ext" "$color/proof/controls/$entry-$ext.log"
    done
done

for name in vertex original edited; do
    stage=fragment
    if [[ $name == vertex ]]; then stage=vertex; fi
    emit "$color/proof/compatibility/select.tower" "$stage" --symbol "selected_$name" "smooth-$name.wgsl"
    compare "smooth-$name.wgsl" "$color/proof/compatibility/$name.wgsl"
done
for spec in smooth_fragment:pixel literal_factors:quarter literal_offsets:brighten color_regions:pixel; do
    file=${spec%:*}
    source="$examples/shader_vertex_color/$file.tower"
    reference="$fire/compat/$file-release.spv"
    if [[ $file == color_regions ]]; then
        source="$examples/shader_fragment/$file.tower"
        reference="$color/proof/compatibility/packed-stock.spv"
    fi
    "$tc" "$source" "${common[@]}" --target vulkan1.1 --entry "${spec#*:}" --shader-stage fragment -o "$file.spv"
    spirv-val --target-env vulkan1.1 "$file.spv"
    cmp "$file.spv" "$reference"
    sha256sum "$file.spv"
done
