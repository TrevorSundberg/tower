#!/usr/bin/env bash
# Run in the directory containing the shader, oracle and Vulkan executable.
set -euo pipefail
export MIP_SHA=$(sed -n 's/^sha256=//p' reduce.spv.manifest)
export MIP_SIZE=$(wc -c < reduce.spv)
printf '%s  %s\n' "$MIP_SHA" reduce.spv | sha256sum -c -
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation
export VK_LAYER_VALIDATE_SYNC=1
for variant in 0 1 2; do
    mkdir -p "$variant"
    (
        cd "$variant"
        export MIP_CASE=$variant
        ../oracle
        ../vulkan 2>&1 | tee vulkan.log
        if grep -Ei 'VUID-|validation warning|validation error|SYNC-HAZARD|failed to find layer' vulkan.log; then exit 1; fi
        cmp expected.bin vulkan.bin
        sha256sum initial.bin expected.bin vulkan.bin
    )
done
./edit_test
