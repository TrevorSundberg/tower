#!/usr/bin/env bash
# Run beside the oracle, resident Vulkan application and edit checker.
set -euo pipefail
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation
export VK_LAYER_VALIDATE_SYNC=1
export VK_LAYER_ENABLES=${VK_LAYER_ENABLES:+$VK_LAYER_ENABLES,}VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT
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
