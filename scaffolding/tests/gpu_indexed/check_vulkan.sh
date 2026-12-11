#!/usr/bin/env bash
# Build the headless Vulkan indexed-draw fixture and run it on each selected ICD.
# Usage: check_vulkan.sh [OUTPUT_DIR] [LABEL=ICD_MANIFEST ...]
# With no ICD arguments the loader's default driver selection is used once.
set -euo pipefail
repo=$(cd "$(dirname "$0")/../../.." && pwd)
out=$(realpath -m "${1:-$repo/build/gpu_indexed}")
shift $(( $# > 0 ? 1 : 0 ))
tc=${TOWERC:-$repo/bootstrap/linux-x64/towerc}
# The native development compiler emits the flat fragment stage from its Tower source.
shader_tc=${SHADER_TOWERC:-$repo/build/native/towerc}
libdir=${VULKAN_LIBDIR:-/usr/lib/x86_64-linux-gnu}
mkdir -p "$out"
common=(--foundation "$repo/scaffolding/foundation.tower" --jobs "${JOBS:-4}" --target x86_64-pc-linux-gnu)
"$tc" "$repo/scaffolding/tests/gpu_indexed/vulkan_offscreen.tower" "${common[@]}" \
  --providers "$repo/scaffolding/library/graphics/providers/catalog.tower" --api vulkan \
  --link "$libdir/libvulkan.so.1" --link "$libdir/libatomic.so.1" -o "$out/vulkan_offscreen"
# The CPU raster oracle for the stock bound-color frame.
"$tc" "$repo/scaffolding/examples/native_metal/check_pixels.tower" "${common[@]}" -o "$out/pixels"
"$shader_tc" "$repo/scaffolding/examples/shader_indirect/shaders/flat_fragment.tower" --jobs 1 --target vulkan1.1 \
  --shader-stage fragment --entry pixel -o "$out/flat_fragment.spv"
tar -xOzf "$repo/distributions/tower-vertex-color-b4f16158-linux-x64.tar.gz" tower-vertex-color/vertex.spv > "$out/vertex.spv"
for spv in vertex flat_fragment; do spirv-val --target-env vulkan1.1 "$out/$spv.spv"; done
(cd "$out" && sha256sum vertex.spv flat_fragment.spv)
status=0
run_case() {
  local label=$1 icd=$2 dir="$out/$1"
  mkdir -p "$dir"
  cp "$out"/*.spv "$dir/"
  printf '== %s (%s)\n' "$label" "${icd:-loader default}"
  if (cd "$dir" && env ${icd:+VK_DRIVER_FILES="$icd"} "$out/vulkan_offscreen" > run.log 2>&1); then :; else
    printf 'runner exited %d\n' "$?"; cat "$dir/run.log"; status=1; return
  fi
  cat "$dir/run.log"
  if ! grep -qx 'validation_warnings_errors=0' "$dir/run.log"; then echo "validation messages were reported"; status=1; fi
  for frame in direct indirect; do
    if "$out/pixels" vertex_color < "$dir/$frame.rgba"; then echo "$frame pixels match"; else echo "$frame pixels differ"; status=1; fi
  done
}
if (( $# == 0 )); then run_case default ""; fi
for case in "$@"; do run_case "${case%%=*}" "${case#*=}"; done
exit $status
