#!/usr/bin/env bash
set -euo pipefail
sha256sum -c - <<'SUMS'
614c7033034d8832e88022b6f9041adaf03aa6d15a2947b85101fc5d7c6f26b3  lut.bin
15b947edb8c0a99d3b3718dc80ea70914c5ad0e94eadb16fbd5cd98ebd3e4cf9  grade.spv
bb5612b781d2ac5a6ea9925e1095bb92f9cd78896e802087e52883cd7ce7254e  edited.spv
SUMS
products=(vertex present edit restored grade edited)
if [[ ${1:-} == --frame ]]; then products+=(frame swapped constant_rgb constant_bgr); fi
for product in "${products[@]}"; do
    size=$(wc -c < "$product.spv")
    sha=$(sed -n 's/^sha256=//p' "$product.spv.manifest")
    printf '%s  %s\n' "$sha" "$product.spv" | sha256sum -c -
    export "${product^^}_SIZE=$size" "${product^^}_SHA=$sha"
done
exec ./vulkan_check
