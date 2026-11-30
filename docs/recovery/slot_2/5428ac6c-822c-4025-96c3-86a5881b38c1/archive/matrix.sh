#!/usr/bin/env bash
set -euo pipefail
tc=${TOWERC:-$PWD/build/native/towerc}
s=scaffolding/examples/shader_vertex_color
out=${1:?output directory}
mkdir -p "$out"
for j in 1 4; do for target in vulkan1.1 webgpu-spirv; do for stage in smooth scaled; do
 e=pixel; if [[ $stage == scaled ]]; then e=attenuate; fi
 file="$out/$target-$stage-$j"
 "$tc" "$s/${stage}_fragment.tower" --jobs "$j" --target "$target" --shader-stage fragment --entry "$e" -o "$file.spv" --depfile "$file.d"
 spirv-val --target-env vulkan1.1 "$file.spv"
 spirv-dis "$file.spv" -o "$file.dis"
 cmp "$file.spv" "$out/vulkan1.1-$stage-1.spv"
 sha256sum "$file.spv"
done; done; done
