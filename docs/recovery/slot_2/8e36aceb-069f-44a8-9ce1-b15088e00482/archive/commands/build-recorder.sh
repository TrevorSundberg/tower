#!/bin/bash
set -euo pipefail
B="$W/recorder"
mkdir "$B"
cp -a "$W/win/source" "$B/source"
s=scaffolding/library/graphics/vulkan/swapchain.tower
cmp "$s" "$B/source/$s"
sed -i 's/vkGetPhysicalDeviceSurfacePresentModesKHR(ctx/recorder_surface_modes(ctx/g' "$B/source/$s"
test "$(rg -o 'recorder_surface_modes\(ctx' "$B/source/$s" | wc -l)" -eq 2
cat "$E/commands/record_unavailable.tower" >> "$B/source/$s"
export MINGW_SYSROOT="$W/win/sdk/usr/x86_64-w64-mingw32" MINGW_GCC_LIB="$W/win/sdk/usr/lib/gcc/x86_64-w64-mingw32/12-posix" SDL3_ROOT="$W/win/sdl3" VULKAN_IMPORT_LIB="$W/win/vulkan/vulkan-1.lib"
bash "$B/source/scaffolding/examples/build_vulkan_window_win64.sh" "$B/build"
cp -a "$P" "$B/package"
cp "$B/build/tower_vulkan_window.exe" "$B/package/"
(cd "$B/package" && sha256sum tower_vulkan_window.exe)
