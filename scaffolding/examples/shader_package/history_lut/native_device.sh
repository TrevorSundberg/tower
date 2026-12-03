#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cd "${1:?build and readback directory}"
make -f "$here/Makefile" native_readback TOWERC="${TOWERC:?Linux compiler}" SDK="${SDK:?Vulkan tools prefix}" \
    CC="${CC:-clang}" SYSROOT="${TOWER_SYSROOT:-/}" LOADER="${VULKAN_LOADER:?Vulkan loader library}" MATH_LIBRARY="${MATH_LIBRARY:?C math library}"
./native_readback > device.log 2>&1 || { cat device.log >&2; exit 1; }
cat device.log
if grep -E 'Validation (Error|Warning)|VUID-' device.log; then exit 1; fi
