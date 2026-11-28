#!/usr/bin/env bash
# Linux x64 cross-build of the ordinary Tower sample using the packaged compiler.
set -euo pipefail
if [[ $# != 5 ]]; then
    echo "Usage: $0 OUTPUT_DIRECTORY SDL3.framework VulkanSDK/macOS libSystem.tbd notices_directory" >&2
    exit 2
fi
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
mkdir -p "$1"
out=$(cd "$1" && pwd)
sdl=$(realpath "$2")
vulkan=$(realpath "$3")
system_tbd=$(realpath "$4")
notices=$(realpath "$5")
archive=$out/Tower-Vulkan-Window-macOS-universal.tar.gz
for f in "$sdl/SDL3" "$vulkan/lib/libvulkan.1.dylib" "$vulkan/lib/libMoltenVK.dylib" \
         "$vulkan/../Applications/vkcube.app/Contents/Resources/vulkan/icd.d/MoltenVK_icd.json" \
         "$system_tbd" "$notices/SDL-LICENSE.txt" "$notices/Vulkan-Loader-LICENSE.txt" "$notices/MoltenVK-LICENSE.txt"; do
    [[ -s $f ]] || { echo "Missing package input $f" >&2; exit 1; }
done
work=$(mktemp -d "$out/.macos-window-XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
app="$work/Tower Vulkan Window.app"
contents=$app/Contents
frameworks=$contents/Frameworks
resources=$contents/Resources
mkdir -p "$contents/MacOS" "$frameworks" "$resources/vulkan/icd.d"
cp "$here/Info.plist" "$contents/"
cp -a "$notices" "$resources/Notices"
cp -a "$sdl" "$frameworks/SDL3.framework"
cp -L "$vulkan/lib/libvulkan.1.dylib" "$frameworks/libvulkan.1.dylib"
cp "$vulkan/lib/libMoltenVK.dylib" "$frameworks/"
cp "$vulkan/../Applications/vkcube.app/Contents/Resources/vulkan/icd.d/MoltenVK_icd.json" "$resources/vulkan/icd.d/"
cd "$root"
(cd bootstrap/linux-x64 && sha256sum -c --quiet SHA256SUMS)
tc=$root/bootstrap/linux-x64/towerc
entry=scaffolding/examples/tower_vulkan_window.tower
runtime_exports=tower_allocate,tower_deallocate,tower_strict_float_binary,tower_strict_float_from_integer,tower_trap
# Serialize writers to the same persistent slice cache and publish via rename.
exec {lockfd}>"$out/.macos-window.lock"
flock "$lockfd"
source "$here/build_slice.sh"
build_slice arm64
build_slice x86_64
llvm-lipo-19 -create "$out/slices/arm64/TowerVulkanWindow" "$out/slices/x86_64/TowerVulkanWindow" -output "$contents/MacOS/TowerVulkanWindow"
chmod +x "$contents/MacOS/TowerVulkanWindow" "$frameworks"/lib*.dylib
# Retain published vendor signatures and seal the nested code into the app.
rcodesign sign --shallow --exclude "Contents/Frameworks/**" --timestamp-url none "$app"
for binary in "$contents/MacOS/TowerVulkanWindow" "$frameworks/SDL3.framework/SDL3" "$frameworks"/*.dylib; do
    llvm-lipo-19 "$binary" -verify_arch arm64 x86_64
    for arch in arm64 x86_64; do
        thin=$work/$arch-check-image
        llvm-lipo-19 "$binary" -thin "$arch" -output "$thin"
        llvm-otool-19 -l "$thin" | grep -F "cmd LC_CODE_SIGNATURE" >/dev/null
    done
done
cmp "$frameworks/libMoltenVK.dylib" "$vulkan/lib/libMoltenVK.dylib"
cmp "$frameworks/libvulkan.1.dylib" "$vulkan/lib/libvulkan.1.dylib"
cmp "$frameworks/SDL3.framework/SDL3" "$sdl/SDL3"
chmod -R a+rX "$app"
# Preserve relative framework symlinks and executable permissions for Finder.
tar -C "$work" -czf "$work/package.tar.gz" 'Tower Vulkan Window.app'
mv "$work/package.tar.gz" "$archive"
printf '%s\n' "$archive"
