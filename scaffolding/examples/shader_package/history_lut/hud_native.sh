#!/usr/bin/env bash
set -euo pipefail
for product in vertex camera hud edited restored wrapped; do
    digest=$(sed -n 's/^sha256=//p' "$product.spv.manifest")
    printf '%s  %s\n' "$digest" "$product.spv" | sha256sum -c -
    export "${product^^}_SIZE=$(wc -c < "$product.spv")" "${product^^}_SHA=$digest"
done
exec ./vulkan_check
