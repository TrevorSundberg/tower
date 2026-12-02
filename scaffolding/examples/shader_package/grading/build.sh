#!/usr/bin/env bash
# Stage selections use module identities under the source resource root.
set -euo pipefail
out=$(realpath -m "${1:?output directory required}")
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "$here/../../..")
: "${TOWERC:?absolute compiler path required}" "${SDK:?Vulkan SDK required}"
mkdir -p "$out"
cd "$out"
common=(--jobs 1 --foundation "$src/foundation.tower" --providers "$src/library/graphics/providers/catalog.tower" --emit shader)
for ext in wgsl spv; do
    target=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then target=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    for name in grade edited vertex; do
        stage=fragment
        source=$here/select.tower
        case $name in
            grade) symbol=selected_fragment ;;
            edited) symbol=selected_edit ;;
            vertex) symbol=selected_vertex; stage=vertex; source=$here/../color/select_vertex.tower ;;
        esac
        "$TOWERC" "$source" "${common[@]}" "${target[@]}" --shader-stage "$stage" --symbol "$symbol" \
            --shader-asset "$name" --depfile "$name.$ext.d" -o "$name.$ext"
        if [[ $ext == spv ]]; then "$SDK/bin/spirv-val" --target-env vulkan1.1 "$name.$ext"; fi
    done
done

# Failed requests must leave both the selected asset and its receipt intact.
for ext in wgsl spv; do
    target=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then target=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    cp "grade.$ext" "rejected.$ext"
    cp "grade.$ext.manifest" "rejected.$ext.manifest"
    for entry in collision wrong_sampler missing_image grade; do
        stage=fragment
        source=$here/rejected.tower
        case $entry in
            collision) reason='image and sampler bindings collide' ;;
            wrong_sampler) reason='expected filterable 3D image' ;;
            missing_image) reason='sampler requires an image binding' ;;
            grade) stage=vertex; source=$here/grading.tower; reason='3D sampling requires a Vulkan or WGSL fragment' ;;
        esac
        if "$TOWERC" "$source" "${common[@]}" "${target[@]}" --shader-stage "$stage" --entry "$entry" \
            --shader-asset grade -o "rejected.$ext" > "$entry-$ext.log" 2>&1; then
            echo "unexpected acceptance of $entry for $ext" >&2; exit 1
        fi
        grep -F "$reason" "$entry-$ext.log"
        cmp "grade.$ext" "rejected.$ext"
        cmp "grade.$ext.manifest" "rejected.$ext.manifest"
    done
done
