#!/usr/bin/env bash
set -euo pipefail
out=$(realpath -m "${1:?output directory}")
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "${TOWER_SHADER_RESOURCES:-$here/../../..}")
mkdir -p "$out"
args=(--foundation "$src/foundation.tower" --providers "$src/library/graphics/providers/catalog.tower" --jobs 1
      --emit shader --shader-stage compute --symbol selected --shader-asset neighborhood --workgroup-size 8x8x1)
"$TOWERC" "${2:-$here/select.tower}" "${args[@]}" --target wasm32-unknown-unknown --webidl -o "$out/neighborhood.wgsl"
"$TOWERC" "${2:-$here/select.tower}" "${args[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$out/neighborhood.spv"
"$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/neighborhood.spv"
"$SDK/bin/spirv-dis" "$out/neighborhood.spv" -o "$out/neighborhood.spvasm"
