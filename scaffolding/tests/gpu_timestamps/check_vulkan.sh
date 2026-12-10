#!/usr/bin/env bash
# Build the headless Vulkan timestamp fixture and run it on each selected ICD.
# Usage: check_vulkan.sh [OUTPUT_DIR] [LABEL=ICD_MANIFEST ...]
# With no ICD arguments the loader's default driver selection is used once.
set -euo pipefail
repo=$(cd "$(dirname "$0")/../../.." && pwd)
out=$(realpath -m "${1:-$repo/build/gpu_timestamps}")
shift $(( $# > 0 ? 1 : 0 ))
tc=${TOWERC:-$repo/bootstrap/linux-x64/towerc}
# The native development compiler emits the pinned Vulkan 1.1 stages from their Tower sources.
shader_tc=${SHADER_TOWERC:-$repo/build/native/towerc}
libdir=${VULKAN_LIBDIR:-/usr/lib/x86_64-linux-gnu}
mkdir -p "$out"
"$tc" "$repo/scaffolding/tests/gpu_timestamps/vulkan_offscreen.tower" \
  --foundation "$repo/scaffolding/foundation.tower" \
  --providers "$repo/scaffolding/library/graphics/providers/catalog.tower" --jobs "${JOBS:-4}" \
  --target x86_64-pc-linux-gnu --api vulkan \
  --link "$libdir/libvulkan.so.1" --link "$libdir/libatomic.so.1" -o "$out/vulkan_offscreen"
for spec in count:compute:vertex_count flat_vertex:vertex:vertex flat_fragment:fragment:pixel; do
  IFS=: read -r name stage entry <<<"$spec"
  "$shader_tc" "$repo/scaffolding/examples/shader_indirect/shaders/$name.tower" --jobs 1 --target vulkan1.1 \
    --shader-stage "$stage" --entry "$entry" -o "$out/$name.spv"
  spirv-val --target-env vulkan1.1 "$out/$name.spv"
done
(cd "$out" && sha256sum count.spv flat_vertex.spv flat_fragment.spv)
# The flat indirect image matches the CPU fixture used by examples/native_gpu_indirect.
expected=e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d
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
  if ! grep -qx 'vertex_count=3' "$dir/run.log"; then echo "missing vertex_count=3"; status=1; fi
  if [[ $(grep -c '^timestamp\[' "$dir/run.log") != 4 ]]; then echo "expected four timestamps"; status=1; fi
  if ! grep -qx 'validation_warnings_errors=0' "$dir/run.log"; then echo "validation messages were reported"; status=1; fi
  if ! (cd "$dir" && echo "$expected  surface.rgba" | sha256sum -c -); then status=1; fi
}
if (( $# == 0 )); then run_case default ""; fi
for case in "$@"; do run_case "${case%%=*}" "${case#*=}"; done
exit $status
