#!/usr/bin/env bash
set -euo pipefail
prior=$(realpath "${1:?extracted PR 119 evidence}")
matrix=$(realpath "${2:?camera_probes output}")
site=$(realpath -m "${3:?site directory}")
here=$(cd "$(dirname "$0")" && pwd)
(cd "$prior" && sha256sum -c --quiet SHA256SUMS && sha256sum -c --quiet FRAME_WORD_SHA256SUMS)
mkdir -p "$site"
cd "$site"
cp "$prior/site"/{vertex.spv,vertex.spv.manifest} .
cp "$prior/frame_word/site"/{index.html,control.wgsl,vertex.wgsl,vertex.wgsl.manifest,lut.bin,even.bin,odd.bin} .
for ext in spv spv.manifest; do cp "$prior/frame_word/site/camera.$ext" "threshold.$ext"; done
for name in camera complement edited_mask restored_mask; do cp "$matrix/$name".{wgsl,spv}{,.manifest} .; done
cp "$matrix"/{nested,slot_lane}.wgsl{,.manifest} .
cp "$matrix/camera_cases.wasm" "$here/webgpu.mjs" .
# Binary16 values -0.5, 0.25, 2, 8156 at the second texel of each history.
for input in even.bin odd.bin; do printf '\000\270\000\064\000\100\367\157' | dd of="$input" bs=1 seek=8 conv=notrunc status=none; done
"$TOWERC" "$here/camera_reference.tower" --foundation "$here/../../../foundation.tower" --jobs 1 --target wasm32-unknown-unknown -o camera_reference.wasm
make -f "$here/Makefile" TOWERC="$TOWERC" SDK="$SDK" CC="$CC" SYSROOT="${TOWER_SYSROOT:-/}" LOADER="${LOADER:-$SDK/lib/libvulkan.so.1}"
