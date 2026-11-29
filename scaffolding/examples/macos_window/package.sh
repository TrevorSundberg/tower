#!/usr/bin/env bash
# Linux x64 cross-build of the ordinary Tower sample using the packaged compiler.
set -euo pipefail
if (( $# < 5 || $# > 6 )); then
    echo "Usage: $0 OUTPUT_DIRECTORY SDL3.framework VulkanSDK/macOS libSystem.tbd notices_directory [shader_kit]" >&2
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
if (( $# == 6 )); then
    manifest_dir=$(realpath "$6")
    kit=$manifest_dir
    if [[ -f "$kit/linux/towerc" ]]; then
        kit=$kit/linux
    elif [[ ! -f "$kit/SHA256SUMS" && ${kit##*/} == linux ]]; then
        manifest_dir=$(dirname "$kit")
    fi
    (cd "$manifest_dir" && sha256sum -c --quiet SHA256SUMS)
    tc=$kit/towerc
    driver=$kit/bin/towerc
    runtime_dir=$kit/bin/share/tower
    export PATH="$kit/bin:$PATH"
else
    tc=$(realpath -m "${TOWERC:-$root/build/native/towerc}")
    driver=$tc
    runtime_dir=$(dirname "$tc")/share/tower
fi
[[ -x "$tc" ]] || { echo "Missing Tower compiler: $tc. Run bash playground/scripts/build-native.sh." >&2; exit 1; }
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
install -m 0644 "$here/COMPONENTS.txt" "$resources/Notices/COMPONENTS.txt"
cp -a "$sdl" "$frameworks/SDL3.framework"
cp -L "$vulkan/lib/libvulkan.1.dylib" "$frameworks/libvulkan.1.dylib"
cp "$vulkan/lib/libMoltenVK.dylib" "$frameworks/"
cp "$vulkan/../Applications/vkcube.app/Contents/Resources/vulkan/icd.d/MoltenVK_icd.json" "$resources/vulkan/icd.d/"
cd "$root"
compile_module() {
    local src=$1 dest=$2 stage=$3 entry=$4
    install -m 0644 "$src" "$dest.tower"
    "$tc" "$dest.tower" --target vulkan1.1 --shader-stage "$stage" --entry "$entry" -o "$dest.spv"
    spirv-val --target-env vulkan1.1 "$dest.spv"
}
declare -A fields
for name in triangle color color_regions_push; do
    case $name in
        triangle) stage=vertex; export_name=vertex ;;
        *) stage=fragment; export_name=pixel ;;
    esac
    compile_module "$root/scaffolding/examples/shader_fragment/$name.tower" "$resources/$name" "$stage" "$export_name"
    size=$(stat -c %s "$resources/$name.spv")
    digest=$(sha256sum <"$resources/$name.spv")
    printf -v 'fields[$name]' '{path: "%s.spv", bytes: %s, digest: "%s"}' "$name" "$size" "${digest%% *}"
done
# Build the reviewed native stages. Keep their half-screen vertex separate
# from the Finder window's full-screen triangle with the same filename.
indirect=$root/scaffolding/examples/shader_indirect
generated=$resources/generated_draw
mkdir "$generated"
for spec in count:compute:vertex_count triangle:vertex:vertex draw_color:fragment:pixel; do
    IFS=: read -r name stage export_name <<< "$spec"
    compile_module "$indirect/shaders/$name.tower" "$generated/$name" "$stage" "$export_name"
done
(cd "$generated" && sha256sum -c - <<'SUMS'
4183cf7286a62dcdebe29cc7d556d99d657b82c782806f1db306212c15a2ebf7  count.spv
5a694b3ee348be8f3a2957845acf0976c7564601f500e7c934a2fb9766f030d1  triangle.spv
419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70  draw_color.spv
SUMS
)
# Execute the same integer CPU oracle as the Linux capture checker.
(
    cd "$work"
    for unit in fixture shaders/draw_color; do
        "$tc" "$indirect/$unit.tower" --library -o "${unit##*/}.o"
    done
    opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_trap \
        "$runtime_dir/runtime-host-linux-x64.ll" -o fixture.bc
    llc-19 -relocation-model=pic -function-sections -data-sections -filetype=obj fixture.bc -o runtime.o
    cc -Wl,--gc-sections fixture.o draw_color.o runtime.o -o fixture
    for mode in initial inputs color zero three; do
        ./fixture "$mode" >"$generated/$mode.bin"
        cmp "$generated/$mode.bin" "$indirect/data/$mode.bin"
    done
    for shape in clear triangle; do
        ./fixture "$shape" 720 450 >"$generated/large-$shape.rgba"
        ./fixture "$shape" 511 293 >"$generated/small-$shape.rgba"
    done
)
entry=$out/bundle_entry.tower
runtime_exports=tower_allocate,tower_deallocate,tower_strict_float_binary,tower_strict_float_from_integer,tower_strict_float_to_integer,tower_trap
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
