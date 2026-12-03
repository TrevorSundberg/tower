#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=$(realpath -m "${1:?output directory}")
kit=$(dirname "${TOWERC:?Linux SDK compiler}")
resources=${TOWER_SHADER_RESOURCES:-$kit/share/tower}
mkdir -p "$out"
common=(--foundation "$resources/foundation.tower" --providers "$resources/library/graphics/providers/catalog.tower"
    --jobs 1 --emit shader --shader-stage compute --symbol selected --shader-asset atlas_mip --workgroup-size 8x8x1)
case ${2:-both} in both|vulkan|webgpu) ;; *) echo "expected vulkan, webgpu or both" >&2; exit 2;; esac
if [[ ${2:-both} != webgpu ]]; then
    "$TOWERC" "$here/select_native.tower" "${common[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$out/atlas.spv"
    "$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/atlas.spv"
    "$SDK/bin/spirv-dis" "$out/atlas.spv" -o "$out/atlas.spvasm"
fi
if [[ ${2:-both} != vulkan ]]; then
    "$TOWERC" "$here/select_browser.tower" "${common[@]}" --target wasm32-unknown-unknown --webidl -o "$out/atlas.wgsl"
fi
