#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cd "${1:?native_products output directory}"
"$TOWERC" "$here/native_readback.tower" --foundation "$here/../../../foundation.tower" --jobs 1 --target x86_64-pc-linux-gnu \
    --cc "${CC:-clang}" --sysroot "${TOWER_SYSROOT:-/}" --link "${VULKAN_LOADER:?Vulkan loader library}" --link "${MATH_LIBRARY:?C math library}" -o readback
for p in vertex present other; do
    name=${p^^}
    sha=$(sed -n 's/^sha256=//p' "$p.spv.manifest")
    printf '%s  %s.spv\n' "$sha" "$p" | sha256sum -c -
    export "${name}_SIZE=$(wc -c < "$p.spv")" "${name}_SHA=$sha"
done
./readback > device.log 2>&1 || { cat device.log >&2; exit 1; }
cat device.log
if grep -E 'Validation Error|VUID-' device.log; then exit 1; fi
