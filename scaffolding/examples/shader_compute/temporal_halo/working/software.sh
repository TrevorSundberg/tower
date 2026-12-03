#!/usr/bin/env bash
# Run only the three captured-input variations produced by working/check.sh.
set -euo pipefail
out=$(realpath "${1:?working/check.sh output}")
here=$(cd "$(dirname "$0")" && pwd)
halo=$(dirname "$here")
scaffolding=$(realpath "$halo/../../..")
: "${VK_DRIVER_FILES:?set the software Vulkan ICD JSON path}" "${CHROMIUM:?set Chromium executable}"
target=(--jobs 1 --target x86_64-pc-linux-gnu)
"$TOWERC" "$here/packet.tower" --library "${target[@]}" -o "$out/packet.o"
"$TOWERC" --link-executable "$out/packet.o" "${target[@]}" --sysroot "${TOWER_SYSROOT:-/}" -o "$out/packet"
"$TOWERC" "$halo/vulkan.tower" --foundation "$scaffolding/foundation.tower" "${target[@]}" \
    --sysroot "${TOWER_SYSROOT:-/}" --cc "${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin/clang" \
    --link "$SDK/lib/libvulkan.so.1" -o "$out/vulkan"
echo "5adfc53ba88c3cca243146aa0e0c84eaf22d3278825055108611f82fcb4c2c38  $halo/draw_working_color.bin" | sha256sum -c
for variant in working color_edit helper_edit; do
    (
        cd "$out/$variant"
        "$out/packet" upload < "$halo/draw_working_color.bin" > initial.bin
        "$out/packet" "$variant" < "$halo/draw_working_color.bin" > expected.bin
        export HALO_WIDTH=2 HALO_HEIGHT=2
        HALO_SIZE=$(wc -c < neighborhood.spv)
        HALO_SHA=$(sed -n 's/^sha256=//p' neighborhood.spv.manifest)
        export HALO_SIZE HALO_SHA
        "$out/vulkan" > software.log
        cmp vulkan.bin expected.bin
    )
done
cp "$halo/webgpu.mjs" "$out/halo_webgpu.mjs"
cp "$here/webgpu.mjs" "$out/webgpu.mjs"
touch "$out/index.html"
port=${HALO_PORT:-19865}
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$out" > "$out/http.log" 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || true' EXIT
for ((i=0;i<50;i++)); do
    kill -0 "$server"
    if curl -fsS "http://127.0.0.1:$port/index.html" >/dev/null 2>&1; then break; fi
    sleep .1
done
node "$scaffolding/examples/shader_package/grading/browser_check.mjs" "http://127.0.0.1:$port/" "$out/webgpu.json"
