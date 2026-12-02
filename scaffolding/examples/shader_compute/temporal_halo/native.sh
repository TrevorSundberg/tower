#!/usr/bin/env bash
# Run in the directory containing the generated modules and fixture bytes.
set -euo pipefail
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation VK_LAYER_VALIDATE_SYNC=1
run() {
    local dir=$1 shader=$2 expected=$3
    export HALO_WIDTH=$4 HALO_HEIGHT=$5
    cp "$shader.spv" "$dir/neighborhood.spv"
    export HALO_SIZE=$(wc -c < "$shader.spv")
    export HALO_SHA=$(sed -n 's/^sha256=//p' "$shader.spv.manifest")
    (cd "$dir" && ../vulkan) 2>&1 | tee "$dir/vulkan.log"
    if grep -Ei 'VUID-|validation warning|validation error|SYNC-HAZARD|failed to find layer' "$dir/vulkan.log"; then exit 1; fi
    cmp "$expected" "$dir/vulkan.bin"
    sha256sum "$dir/vulkan.bin"
}

for name in neighborhood edited; do
    mkdir -p "$name"
    cp initial.bin "$name/"
    expected=expected.bin
    if [[ $name == edited ]]; then expected=edited.bin; fi
    run "$name" "$name" "$expected" 13 11
done

i=0
while read -r extent rest; do
    run "case-$i" neighborhood "case-$i/expected.bin" "${extent%x*}" "${extent#*x}"
    ((i+=1))
done < cases.txt
