#!/usr/bin/env bash
set -euo pipefail
out=$(realpath -m "${1:?output directory}")
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "$here/../../..")
mkdir -p "$out"
common=(--foundation "$src/foundation.tower" --providers "$src/library/graphics/providers/catalog.tower" --jobs 1 --emit shader)
for ext in wgsl spv; do
    target=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then target=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    "$TOWERC" "$here/present.tower" "${common[@]}" "${target[@]}" --shader-stage fragment --entry present --shader-asset present --depfile "$out/present.$ext.d" -o "$out/present.$ext"
    "$TOWERC" "$here/../color/select_vertex.tower" "${common[@]}" "${target[@]}" --shader-stage vertex --symbol selected_vertex --shader-asset vertex -o "$out/vertex.$ext"
done
"$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/present.spv"
"$SDK/bin/spirv-dis" "$out/present.spv" -o "$out/present.spvasm"
"$TOWERC" "$here/logc.tower" --jobs 1 --foundation "$src/foundation.tower" --target wasm32-unknown-unknown -o "$out/logc.wasm"
"$TOWERC" "$here/history_inputs.tower" --jobs 1 --foundation "$src/foundation.tower" --target wasm32-unknown-unknown -o "$out/inputs.wasm"
"$TOWERC" "$here/reference_check.tower" --jobs 1 --foundation "$src/foundation.tower" --target wasm32-unknown-unknown -o "$out/reference.wasm"
