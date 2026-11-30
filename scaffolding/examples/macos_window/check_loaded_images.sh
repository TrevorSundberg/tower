#!/usr/bin/env bash
set -euo pipefail
frameworks="$1/Contents/Frameworks"
manifest="$1/Contents/Resources/vulkan/icd.d/MoltenVK_icd.json"
# Apple and the loader can spell the same path through symlinks or '..'.
require_file() {
    local wanted=$1 list=$2 path
    while IFS= read -r path; do
        if [[ "$path" -ef "$wanted" ]]; then return 0; fi
    done <"$list"
    echo "Missing $wanted in $list" >&2
    return 1
}
sed -n 's/.*Found ICD manifest file \(.*\), version .*/\1/p' app.stderr >icd-paths.txt
sed -En 's/^dyld\[[0-9]+\]: <[^>]+> (\/.*)$/\1/p' app.stderr >dyld-images.txt
require_file "$manifest" icd-paths.txt
for library in libvulkan.1.dylib libMoltenVK.dylib SDL3.framework/SDL3; do
    require_file "$frameworks/$library" dyld-images.txt
done
