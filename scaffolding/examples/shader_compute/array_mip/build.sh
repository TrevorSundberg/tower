#!/usr/bin/env bash
set -euo pipefail
out=$(realpath -m "${1:?output directory}")
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "$here/../../..")
mkdir -p "$out"
common=(--foundation "$src/foundation.tower" --providers "$src/library/graphics/providers/catalog.tower" --jobs 1 --emit shader
    --shader-stage compute --symbol selected --shader-asset array_mip --workgroup-size 8x8x1)
"$TOWERC" "$here/select.tower" "${common[@]}" --target wasm32-unknown-unknown --webidl -o "$out/reduce.wgsl"
"$TOWERC" "$here/select.tower" "${common[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$out/reduce.spv"
"$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/reduce.spv"
"$SDK/bin/spirv-dis" "$out/reduce.spv" -o "$out/reduce.spvasm"
