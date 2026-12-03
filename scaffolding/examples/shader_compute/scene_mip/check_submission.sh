#!/usr/bin/env bash
# Run in the fixture-only directory with initial.bin in place.
set -euo pipefail
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation
# Select the synchronization setting supported by the installed layer.
IFS=: read -ra paths <<< "${VK_LAYER_PATH:-/etc/vulkan/explicit_layer.d:/usr/share/vulkan/explicit_layer.d}"
for path in "${paths[@]}"; do
    manifest=$path/VkLayer_khronos_validation.json
    if [[ -f $manifest ]]; then break; fi
done
if [[ -f $manifest ]] && grep -q '"validate_sync"' "$manifest"; then
    unset VK_LAYER_ENABLES
    export VK_LAYER_VALIDATE_SYNC=1
else
    unset VK_LAYER_VALIDATE_SYNC
    export VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT
fi
strace -f -qq -e trace=%file -o files.trace "${1:?installed Vulkan executable}" >device.log 2>&1 || { cat device.log >&2; exit 1; }
grep -F '(hardware)' device.log
grep -Fx 'submitted=1' device.log
grep -Fx 'fence=signaled' device.log
grep -Eq 'openat\(.*libVkLayer_khronos_validation\.so".* = [0-9]+' files.trace
if grep -Ei 'VUID-|SYNC-HAZARD|validation (warning|error)|failed to find layer' device.log ||
    grep -Ei '\.(tower|spv|wgsl|manifest)"' files.trace; then exit 1; fi
