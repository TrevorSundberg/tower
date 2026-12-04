#!/usr/bin/env bash
# Run from the Tower checkout on an idle physical Vulkan/WebGPU executor.
set -euo pipefail
out=$(realpath -m "${1:?new output directory}")
mkdir "$out"
here=$(cd "$(dirname "$0")" && pwd)
halo=$(dirname "$here")
root=$(git -C "$here" rev-parse --show-toplevel)
export TOWER_SHADER_RESOURCES=${TOWER_SHADER_RESOURCES:-$(dirname "$TOWERC")/share/tower}
args=(--target x86_64-pc-linux-gnu --jobs 1 --foundation "$root/scaffolding/foundation.tower"
      --cc "${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin/clang" --sysroot "${TOWER_SYSROOT:-/}")
"$TOWERC" "$here/oracle.tower" "${args[@]}" --link "${LIBM:-/lib/x86_64-linux-gnu/libm.so.6}" -o "$out/oracle"
"$TOWERC" "$halo/vulkan.tower" "${args[@]}" --link "${VULKAN_LOADER:-$SDK/lib/libvulkan.so.1}" -o "$out/vulkan"
mkdir "$out/edit-src"
cp "$here/select.tower" "$out/edit-src/"
sed 's/(convert(f32, col) - 1.0) - shift_x/(convert(f32, col) - 1.0) + shift_x/' "$here/neighborhood.tower" > "$out/edit-src/neighborhood.tower"
bash "$halo/build.sh" "$out/modules" "$here/select.tower"
bash "$halo/build.sh" "$out/edit-modules" "$out/edit-src/select.tower"
cases=({0..9} flip)
for name in "${cases[@]}"; do
    mkdir "$out/$name"
    (cd "$out/$name"
     modules=$out/modules; export HALO_MODE=$name
     unset HALO_FLIP
     if [[ $name == flip ]]; then modules=$out/edit-modules; export HALO_FLIP=1 HALO_MODE=0; fi
     ../oracle
     cp "$modules"/neighborhood.{wgsl,spv} .
     export HALO_WIDTH=13 HALO_HEIGHT=11 HALO_SECOND_SLOT=164 HALO_COMBINED=1
     HALO_SIZE=$(stat -c%s neighborhood.spv); HALO_SHA=$(cut -d= -f2 < <(grep '^sha256=' "$modules/neighborhood.spv.manifest"))
     export HALO_SIZE HALO_SHA
     ../vulkan >vulkan.log 2>&1 || { cat vulkan.log >&2; exit 1; }
     grep -Fxq 'discrete GPU (hardware)' vulkan.log && grep -Fxq 'fence=signaled' vulkan.log || { cat vulkan.log >&2; exit 1; }
     if grep -Ei 'VUID-|SYNC-HAZARD|validation (error|warning)' vulkan.log; then exit 1; fi
     HALO_RESULT=vulkan.bin ../oracle | tee vulkan.compare)
done
if cmp -s "$out/0/expected.bin" "$out/flip/expected.bin"; then echo 'Jitter edit failed to distinguish the fixture' >&2; exit 1; fi
node "$here/browser.mjs" "$out" "${cases[@]}"
for name in "${cases[@]}"; do
    (cd "$out/$name"; export HALO_MODE=$name; unset HALO_FLIP
     if [[ $name == flip ]]; then export HALO_MODE=0 HALO_FLIP=1; fi
     HALO_RESULT=webgpu.bin ../oracle | tee webgpu.compare)
done
