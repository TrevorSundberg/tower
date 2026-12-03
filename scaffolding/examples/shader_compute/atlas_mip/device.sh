#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
modules=$(realpath -e "${1:?compiled module directory}")
out=$(realpath -m "${2:?new device output directory}")
mkdir "$out"
cd "$out"
resources=${TOWER_SHADER_RESOURCES:-$(dirname "$TOWERC")/share/tower}
args=(--target x86_64-pc-linux-gnu --foundation "$resources/foundation.tower" --cc "${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin/clang" --sysroot "${TOWER_SYSROOT:-/}" --jobs 1)
"$TOWERC" "$here/oracle.tower" "${args[@]}" -o oracle
"$TOWERC" "$here/vulkan.tower" "${args[@]}" --depfile vulkan.d --link "${VULKAN_LOADER:?Vulkan loader library}" -o vulkan
export ATLAS_SPV=$modules/atlas.spv
ATLAS_BYTES=$(stat -c%s "$ATLAS_SPV")
ATLAS_SHA256=$(sed -n 's/^sha256=//p' "$ATLAS_SPV.manifest")
export ATLAS_BYTES ATLAS_SHA256
for i in 0 1 2 3; do
    mkdir "$i"
    (cd "$i"; export ATLAS_CASE=$i; ../oracle; ../vulkan 2>&1 | tee vulkan.log
     grep -Fxq 'fence=signaled' vulkan.log
     if grep -Ei 'VUID-|SYNC-HAZARD|validation (warning|error)' vulkan.log; then exit 1; fi
     cmp expected.bin vulkan.bin; sha256sum upload.bin state.bin expected.bin vulkan.bin)
done
cp "$modules/atlas.wgsl" "$here/webgpu.mjs" .
touch index.html
port=${ATLAS_PORT:-19743}
python3 -m http.server "$port" --directory "$out" --bind 127.0.0.1 > server.log 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || true' EXIT
env -u VK_INSTANCE_LAYERS node "${ATLAS_BROWSER_CHECK:-$here/../../shader_package/grading/browser_check.mjs}" "http://127.0.0.1:$port/" browser.json
cat browser.json
