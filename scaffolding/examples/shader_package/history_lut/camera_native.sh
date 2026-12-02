#!/usr/bin/env bash
# Run from the prepared camera site. Verify every input before device creation.
set -euo pipefail
for product in vertex threshold camera complement edited_mask restored_mask; do
    size=$(wc -c < "$product.spv")
    sha=$(sed -n 's/^sha256=//p' "$product.spv.manifest")
    printf '%s  %s\n' "$sha" "$product.spv" | sha256sum -c -
    export "${product^^}_SIZE=$size" "${product^^}_SHA=$sha"
done
exec ./vulkan_check
