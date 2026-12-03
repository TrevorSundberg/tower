#!/usr/bin/env bash
# Run after check.sh in the same output directory.
set -euo pipefail
out=$(realpath "${1:?output directory}")
here=$(cd "$(dirname "$0")" && pwd)
halo=$(dirname "$here")
src=$(realpath "$halo/../../..")
target=(--jobs 1 --target x86_64-pc-linux-gnu)
"$TOWERC" "$here/packet.tower" --library "${target[@]}" -o "$out/packet.o"
"$TOWERC" --link-executable "$out/packet.o" "${target[@]}" --sysroot "${TOWER_SYSROOT:-/}" -o "$out/packet"
"$TOWERC" "$halo/vulkan.tower" --foundation "$src/foundation.tower" "${target[@]}" \
    --sysroot "${TOWER_SYSROOT:-/}" --cc "${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin/clang" \
    --link "$SDK/lib/libvulkan.so.1" -o "$out/vulkan"
# Compile the same edited helper on the CPU. The oracle in packet.tower
# independently computes the cross-lane result.
mkdir -p "$out/cpu/source"
mkdir -p "$out/cpu/working"
cp "$halo/working/"{math,working_color}.tower "$out/cpu/working/"
cp "$halo/fixture.tower" "$out/cpu/"
cp "$here/packet.tower" "$out/cpu/source/"
for variant in lane_edit public_widths; do
    cp "$out/$variant/widths.tower" "$out/cpu/source/"
    "$TOWERC" "$out/cpu/source/packet.tower" --library "${target[@]}" -o "$out/$variant/packet.o"
    "$TOWERC" --link-executable "$out/$variant/packet.o" "${target[@]}" --sysroot "${TOWER_SYSROOT:-/}" -o "$out/$variant/packet"
done
for variant in ordinary color_edit depth_edit swap alternate border widths lane_edit public_widths; do
    dir=$out/$variant
    mkdir -p "$dir"
    case $variant in
        color_edit|depth_edit|swap) cp "$out/ordinary"/neighborhood.{wgsl,spv,spv.manifest} "$dir/";;
    esac
    (
        cd "$dir"
        mode=$variant
        if [[ $variant == alternate ]]; then mode=ordinary; fi
        if [[ $variant == public_widths ]]; then mode=widths; fi
        "$out/packet" initial "$mode" > initial.bin
        "$out/packet" expected "$mode" > expected.bin
        if [[ $variant == lane_edit || $variant == public_widths ]]; then
            "$dir/packet" host "$mode" > host.bin
        else
            "$out/packet" host "$mode" > host.bin
        fi
        cmp expected.bin host.bin
        unset HALO_SWAP
        if [[ $variant == swap ]]; then export HALO_SWAP=1; fi
        HALO_SECOND_SLOT=$(sed -n 's/^resource=sampled-2d-float,group1,binding//p' neighborhood.spv.manifest | tail -1)
        HALO_SIZE=$(wc -c < neighborhood.spv)
        HALO_SHA=$(sed -n 's/^sha256=//p' neighborhood.spv.manifest)
        export HALO_WIDTH=13 HALO_HEIGHT=11 HALO_SECOND_SLOT HALO_SIZE HALO_SHA
        "$out/vulkan" > vulkan.log 2>&1
        if grep -Ei 'VUID-|validation warning|validation error|SYNC-HAZARD|failed to find layer' vulkan.log; then exit 1; fi
        cmp expected.bin vulkan.bin
        sha256sum expected.bin vulkan.bin
    )
done
cp "$halo/webgpu.mjs" "$out/halo_webgpu.mjs"
cp "$here/standalone_webgpu.mjs" "$out/webgpu.mjs"
touch "$out/index.html"
port=${HALO_PORT:-19866}
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$out" > "$out/http.log" 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || true' EXIT
for ((i=0;i<50;i++)); do
    kill -0 "$server"
    if curl -fsS "http://127.0.0.1:$port/index.html" >/dev/null 2>&1; then break; fi
    sleep .1
done
node "$src/examples/shader_package/grading/browser_check.mjs" "http://127.0.0.1:$port/" "$out/webgpu.json"
