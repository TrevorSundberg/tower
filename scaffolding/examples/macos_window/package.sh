#!/usr/bin/env bash
# Linux x64 cross-build of the ordinary Tower sample using the packaged compiler.
set -euo pipefail
if [[ $# != 6 ]]; then
    echo "Usage: $0 OUTPUT_DIRECTORY SDL3.framework VulkanSDK/macOS libSystem.tbd notices_directory shader_kit" >&2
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
manifest_dir=$(realpath "$6")
kit=$manifest_dir
if [[ -f "$kit/linux/towerc" ]]; then
    kit=$kit/linux
elif [[ ! -f "$kit/SHA256SUMS" && ${kit##*/} == linux ]]; then
    # The portable demo stores its checksums one level above its compiler.
    manifest_dir=$(dirname "$kit")
fi
[[ -x "$kit/towerc" ]] || { echo "Missing executable shader compiler: $kit/towerc" >&2; exit 1; }
tc=$kit/towerc
archive=$out/Tower-Shader-Window-macOS-universal.tar.gz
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
(cd "$manifest_dir" && sha256sum -c --quiet SHA256SUMS)
declare -A fields
for name in triangle color color_regions_push; do
    case $name in
        triangle) stage=vertex; export_name=vertex ;;
        *) stage=fragment; export_name=pixel ;;
    esac
    install -m 0644 "$root/scaffolding/examples/shader_fragment/$name.tower" "$resources/$name.tower"
    "$tc" "$resources/$name.tower" --target vulkan1.1 --shader-stage "$stage" --entry "$export_name" -o "$resources/$name.spv"
    "$kit/bin/spirv-val" --target-env vulkan1.1 "$resources/$name.spv"
    size=$(stat -c %s "$resources/$name.spv")
    digest=$(sha256sum <"$resources/$name.spv")
    printf -v 'fields[$name]' '{path: "%s.spv", bytes: %s, digest: "%s"}' "$name" "$size" "${digest%% *}"
done
entry=$out/bundle_entry.tower
runtime_exports=tower_allocate,tower_deallocate,tower_strict_float_binary,tower_strict_float_from_integer,tower_trap
# Serialize writers to the same persistent slice cache and publish via rename.
exec {lockfd}>"$out/.macos-window.lock"
flock "$lockfd"
# Embed the identities of this build's validated modules in the native entry.
cat >"$work/entry" <<TOWER
import tower;
import examples.macos_window.bundle_window;
export fn bundle_main(argc: i32, argv: u8**): i32 {
    return run_bundle_window(argc, argv,
        ${fields[triangle]},
        ${fields[color]},
        ${fields[color_regions_push]});
}
TOWER
if ! cmp -s "$work/entry" "$entry"; then mv "$work/entry" "$entry"; fi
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
tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -C "$work" -cf - 'Tower Vulkan Window.app' | gzip -n >"$work/package.tar.gz"
mv "$work/package.tar.gz" "$archive"
printf '%s\n' "$archive"
