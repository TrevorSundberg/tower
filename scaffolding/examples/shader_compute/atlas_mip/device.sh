#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
mode=${3:-both}
case "$mode" in both|native) ;; *) echo 'expected native or both' >&2; exit 2;; esac
modules=$(realpath -e "${1:?compiled module directory}")
out=$(realpath -m "${2:?new device output directory}")
mkdir "$out"
src=$(realpath "$here/../../..")
"${TOWERC:?Linux SDK compiler}" "$here/receiver.tower" --foundation "$src/foundation.tower" --providers "$src/host/tool_targets.tower" \
    --target x86_64-pc-linux-gnu --cc "${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin/clang" --sysroot "${TOWER_SYSROOT:-/}" \
    --link "${VULKAN_LOADER:?Vulkan loader library}" -o "$out/receiver"
cd "$out"
./receiver "$modules/atlas.spv" 2>&1 | tee vulkan.log
grep -Fxq 'PASS atlas' vulkan.log
if grep -Ei 'VUID-|SYNC-HAZARD|validation (warning|error)' vulkan.log; then exit 1; fi
sha256sum [0-3]/*.bin
if [[ $mode == native ]]; then exit 0; fi
cp "$modules/atlas.wgsl" "$here/webgpu.mjs" .
touch index.html
port=${ATLAS_PORT:-19743}
python3 -m http.server "$port" --directory "$out" --bind 127.0.0.1 > server.log 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || true' EXIT
env -u VK_INSTANCE_LAYERS node "${ATLAS_BROWSER_CHECK:-$here/../../shader_package/grading/browser_check.mjs}" "http://127.0.0.1:$port/" browser.json
cat browser.json
