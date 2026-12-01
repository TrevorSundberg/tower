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
    sed -e '/^var draw_triangle/i extern fn check_direct_bases(pass: GpuRenderPass*, command: GpuBuffer*, offset: u64): void;' \
        -e 's/^gpu_draw_indirect(pass,/check_direct_bases(pass,/' "$out/guests/${layout}_flat_four.tower" > "$guest"
    grep -Fxq 'check_direct_bases(pass, command, convert(u64, offset));' "$guest"
    "$cc" "$guest" "${flags[@]}" "${win[@]}" --emit object -o "$out/direct_$layout.obj"
done
"$cc" "$src/direct_oracle.tower" "${flags[@]}" --target x86_64-unknown-linux-gnu --library -o "$out/oracles/direct.o"
"${CC:-cc}" "$out/oracles/direct.o" -o "$out/oracles/direct"
"$out/oracles/direct" > "$out/oracles/direct.rgba"
