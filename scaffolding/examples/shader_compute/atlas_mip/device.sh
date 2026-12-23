#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
mode=${3:-both}
case "$mode" in both|native) ;; *) echo 'expected native or both' >&2; exit 2;; esac
modules=$(realpath -e "${1:?compiled module directory}")
out=$(realpath -m "${2:?new device output directory}")
(
    project=$(mktemp -d)
    trap 'rm -rf -- "$project"' EXIT
    "${TOWERC:?Linux SDK compiler}" "$here/receiver_project.tower" --cc "${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin/clang" -o "$project/build"
    TOWER_PROJECT_DIR="$here" ATLAS_RECEIVER_OUT="$out" "$project/build"
)
cd "$out"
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
if [[ $mode == native ]]; then exit 0; fi
cp "$modules/atlas.wgsl" "$here/webgpu.mjs" .
touch index.html
port=${ATLAS_PORT:-19743}
python3 -m http.server "$port" --directory "$out" --bind 127.0.0.1 > server.log 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || true' EXIT
env -u VK_INSTANCE_LAYERS node "${ATLAS_BROWSER_CHECK:-$here/../../shader_package/grading/browser_check.mjs}" "http://127.0.0.1:$port/" browser.json
cat browser.json
