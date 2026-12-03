#!/usr/bin/env bash
# Replay the stock case built by check.sh against the sealed three-effect packet.
set -euo pipefail
example=$(cd "$(dirname "$0")" && pwd)
stock=$(realpath -e "${1:?expected stock replay directory}")
out=${2:?expected fresh result directory}
mkdir "$out"
input="$stock/input.bin"
echo "9359c3cc31b625f97a181395a51e978895e7a52b9dd99cf2d21b9314c320b9be  $input" | sha256sum -c
for active in 0 1 2 3; do
    "$stock/cases" expected "$active" > "$out/expected-$active.bin"
done
cmp "$input" "$out/expected-0.bin"
cmp "$stock/expected.bin" "$out/expected-3.bin"
browser() {
    local name=$1 requested=$2 active=$3
    node "$example/webgpu.mjs" "$stock/app.wasm" "$stock/module.wgsl" "$input" \
        "$out/expected-$active.bin" "$out/web-$name.bin" --active "$requested" | tee "$out/web-$name.log"
    grep -Fq "\"dispatches\":[[1,1,$active]]" "$out/web-$name.log"
}
for requested in 0 1 2 3 4; do
    active=$requested
    if (( active > 3 )); then active=3; fi
    "$stock/vulkan" "$input" "$out/vk-$requested.bin" --active "$requested" | tee "$out/vk-$requested.log"
    grep -Fx "active_effects=$active" "$out/vk-$requested.log"
    grep -Fx 'fence signaled' "$out/vk-$requested.log"
    grep -Eq '^(discrete|integrated) GPU \(hardware\)$' "$out/vk-$requested.log"
    cmp "$out/expected-$active.bin" "$out/vk-$requested.bin"
    browser "$requested" "$requested" "$active"
done
# Each binding alone limits the two-lane shader. Word 44 ends at byte 180.
INDEXED_FRAME_STORAGE_BYTES=4,3624,96 browser short-control 3 1
INDEXED_FRAME_STORAGE_BYTES=12,176,96 browser short-command 3 1
INDEXED_FRAME_STORAGE_BYTES=12,180,96 browser exact-command 3 2
INDEXED_FRAME_STORAGE_BYTES=12,3624,80 browser short-assets 3 2
INDEXED_FRAME_STORAGE_BYTES=12,16,96 browser no-lanes 3 0
