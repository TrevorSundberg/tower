#!/usr/bin/env bash
# Add direct-draw controls to a prepared indirect matrix.
set -euo pipefail
out=$(realpath "${1:?prepared indirect directory}")
src=scaffolding/tests/d3d12
cc=bootstrap/linux-x64/towerc
flags=(--jobs 1 --foundation scaffolding/foundation.tower)
win=(--target x86_64-pc-windows-msvc)
"$cc" "$src/direct_bases.tower" "${flags[@]}" "${win[@]}" --library -o "$out/direct_provider.obj"
for layout in saved generated; do
    guest="$out/guests/direct_$layout.tower"
    sed -e '/^var draw_triangle/i extern fn check_direct_bases(pass: GpuRenderPass*, command: GpuBuffer*, offset: u64, instances: u32): void;' \
        -e 's/^gpu_draw_indirect(pass, command, convert(u64, offset));/check_direct_bases(pass, command, convert(u64, offset), packet.args.instances);/' "$out/guests/${layout}_flat_four.tower" > "$guest"
    grep -Fxq 'check_direct_bases(pass, command, convert(u64, offset), packet.args.instances);' "$guest"
    "$cc" "$guest" "${flags[@]}" "${win[@]}" --emit object -o "$out/direct_$layout.obj"
    triple="$out/guests/three_$layout.tower"
    sed 's/instances: 1, first_vertex: first_vertex, first_instance: 0/instances: 3, first_vertex: first_vertex, first_instance: 7/' "$guest" > "$triple"
    grep -Fq 'instances: 3, first_vertex: first_vertex, first_instance: 7' "$triple"
    "$cc" "$triple" "${flags[@]}" "${win[@]}" --emit object -o "$out/three_$layout.obj"
done
"$cc" "$src/direct_oracle.tower" "${flags[@]}" --target x86_64-unknown-linux-gnu --library -o "$out/oracles/direct.o"
"${CC:-cc}" "$out/oracles/direct.o" -o "$out/oracles/direct"
"$out/oracles/direct" > "$out/oracles/direct.rgba"
"$out/oracles/direct" instance > "$out/oracles/instance.rgba"
"$out/oracles/direct" three-instances > "$out/oracles/three-instances.rgba"
"$out/oracles/reference" three_instances > "$out/oracles/three_instances.bin"

# The development driver owns the new shader signature. Compile the actual Tower source.
driver=${TOWER_SHADER_COMPILER:-build/native_host/towerc}
"$driver" scaffolding/examples/shader_indirect/shaders/instance_vertex.tower "${flags[@]}" \
    --target vulkan1.1 --shader-stage vertex --entry vertex -o "$out/instance_vertex.spv"
spirv-val --target-env vulkan1.1 "$out/instance_vertex.spv"
spirv-cross "$out/instance_vertex.spv" --hlsl --shader-model 50 --flip-vert-y \
    --hlsl-support-nonzero-basevertex-baseinstance --hlsl-basevertex-baseinstance-binding 1 0 --output "$out/instance_vertex.hlsl"
