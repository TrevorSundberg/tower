#!/usr/bin/env bash
set -euxo pipefail
. .work/paths
src="$W/final edit src"; out="$W/final edit out"
mkdir -p "$src" "$out"
tar -cf - -T "$E/closure.txt" | tar -xf - -C "$src"
cp --remove-destination "$MAC/libSystem.tbd" "$W/vendor/libSystem.tbd"
editargs=("${ARGS[0]}" "${ARGS[1]}" "$W/vendor/libSystem.tbd" "${ARGS[3]}" "$D")
pkg="$src/scaffolding/examples/macos_window/package.sh"
archive=Tower-Shader-Window-macOS-universal.tar.gz
"$pkg" "$out" "${editargs[@]}" > "$E/edit-first.log" 2>&1
cmp "$out/$archive" "$E/$archive"
target=scaffolding/examples/shader_fragment/color_regions_push.tower
chmod u+w "$src/$target"
sed -i 's/11822100/11822101/' "$src/$target"
"$pkg" "$out" "${editargs[@]}" > "$E/shader-only.log" 2>&1
tar xf "$out/$archive" -C "$out"
res="$out/Tower Vulkan Window.app/Contents/Resources"
cmp "$src/$target" "$res/color_regions_push.tower"
cmp "$R/color.spv" "$res/color.spv"; cmp "$R/triangle.spv" "$res/triangle.spv"
digest=$(sha256sum <"$res/color_regions_push.spv"); digest=${digest%% *}
test "$digest" != 419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70
for arch in arm64 x86_64; do
    test "$(grep -c "LINK $arch" "$E/shader-only.log")" = 1
    test "$(grep -c "COMPILE $arch" "$E/shader-only.log")" = 1
    llvm-strings-19 "$out/slices/$arch/TowerVulkanWindow" >"$W/edited-$arch.strings"
    grep -Fx "$digest" "$W/edited-$arch.strings"
done
if grep 'RUNTIME' "$E/shader-only.log"; then exit 1; fi
sha256sum "$out/$archive" > "$W/edited.sha256"
"$pkg" "$out" "${editargs[@]}" > "$E/edit-reuse.log" 2>&1
sha256sum -c "$W/edited.sha256"
test "$(grep -c 'no work to do' "$E/edit-reuse.log")" = 2
cp "$ROOT/$target" "$src/$target"
"$pkg" "$out" "${editargs[@]}" > "$E/edit-restore.log" 2>&1
cmp "$out/$archive" "$E/$archive"
# Producer's six independent link-input touches, on private extracted inputs.
for arch in arm64 x86_64; do
 cpu=$arch; if [[ $arch = x86_64 ]]; then cpu=x64; fi
 (
 cd "$out/slices/$arch"
 ninja -j1 TowerVulkanWindow
 for f in sample.o runtime.o "$W/vendor/libSystem.tbd" "$W/vendor/macOS/lib/libvulkan.1.dylib" "$C/Frameworks/SDL3.framework/SDL3" "$K/bin/share/tower/runtime-macos-$cpu.ll"; do
    ninja -j1 TowerVulkanWindow | grep -Fx 'ninja: no work to do.'
    echo "single touch: $f"
    touch "$f"
    ninja -j1 sample.o | grep -Fx 'ninja: no work to do.'
    ninja -j1 TowerVulkanWindow >"$W/relink.log"
    cat "$W/relink.log"; test "$(grep -c "LINK $arch" "$W/relink.log")" = 1
    ninja -j1 TowerVulkanWindow | grep -Fx 'ninja: no work to do.'
 done
 ) >"$E/relink-$arch.log" 2>&1
done
