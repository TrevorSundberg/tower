#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
modules=$(realpath -e "${1:?module directory}")
out=$(realpath -m "${2:?new output directory}")
mkdir "$out"
resources=${TOWER_SHADER_RESOURCES:-$(realpath "$here/../../../..")}
args=(--foundation "$resources/foundation.tower" --target x86_64-pc-linux-gnu --jobs 1 --cc "${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin/clang" --sysroot "${TOWER_SYSROOT:-/}")
"$TOWERC" "$here/oracle.tower" "${args[@]}" --link "${LIBM:-/usr/lib/x86_64-linux-gnu/libm.so.6}" -o "$out/oracle"
"$TOWERC" "$here/compare.tower" "${args[@]}" -o "$out/compare"
"$TOWERC" "$here/vulkan.tower" "${args[@]}" --link "${VULKAN_LOADER:?Vulkan loader library}" -o "$out/vulkan"
export SURFACE_SPV=$modules/neighborhood.spv
SURFACE_BYTES=$(stat -c%s "$SURFACE_SPV")
SURFACE_SHA=$(sed -n 's/^sha256=//p' "$SURFACE_SPV.manifest")
export SURFACE_BYTES SURFACE_SHA
for i in 0 1 2 3 4; do
    mkdir "$out/$i"
    (cd "$out/$i"; SURFACE_CASE=$i ../oracle; ../vulkan >vulkan.log 2>&1 || { cat vulkan.log >&2; exit 1; }
     grep -Fxq fence=signaled vulkan.log
     if grep -Ei 'VUID-|SYNC-HAZARD|validation (error|warning)' vulkan.log; then exit 1; fi
     SURFACE_RESULT=vulkan.bin ../compare | tee vulkan.compare)
done
port=${SURFACE_PORT:-19778}
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$out" >"$out/http.log" 2>&1 &
pid=$!
trap 'kill "$pid"; wait "$pid" || true' EXIT
node "$here/browser.mjs" "$out" "$modules/neighborhood.wgsl" "http://127.0.0.1:$port"
for i in 0 1 2 3 4; do (cd "$out/$i"; SURFACE_RESULT=webgpu.bin ../compare | tee webgpu.compare); done
