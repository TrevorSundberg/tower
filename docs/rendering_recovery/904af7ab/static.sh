#!/usr/bin/env bash
set -euxo pipefail
. .work/paths
app="$W/result/Tower Vulkan Window.app"
diff -qr "$C/Frameworks" "$app/Contents/Frameworks"
diff -qr "$C/Resources/Notices" "$R/Notices"
cmp "$C/Resources/vulkan/icd.d/MoltenVK_icd.json" "$R/vulkan/icd.d/MoltenVK_icd.json"
cmp "$C/Resources/color.spv" "$R/color.spv"
cmp "$WIN/trace/push/sh26" "$R/triangle.spv"
cmp "$WIN/trace/push/sh27" "$R/color_regions_push.spv"
for name in triangle color color_regions_push; do
    cmp "$ROOT/scaffolding/examples/shader_fragment/$name.tower" "$R/$name.tower"
    "$K/bin/spirv-val" --target-env vulkan1.1 "$R/$name.spv"
    "$K/bin/spirv-dis" "$R/$name.spv" -o "$E/$name.spvasm"
done
(cd "$app" && find . -type f -print0 | sort -z | xargs -0 sha256sum) > "$E/app-files.sha256"
(cd "$app" && find . -type l -printf '%p -> %l\n' | sort) > "$E/app-symlinks"
for arch in arm64 x86_64; do
    sl=$W/final/slices/$arch
    # Resolve LC_MAIN in the signed image extracted from the delivered app.
    thin=$W/signed-$arch
    llvm-lipo-19 "$app/Contents/MacOS/TowerVulkanWindow" -thin "$arch" -output "$thin"
    cmds=$E/macho/$arch-TowerVulkanWindow.commands
    entryoff=$(awk '/cmd LC_MAIN/{p=1} p && /entryoff/{print $2; exit}' "$cmds")
    vmaddr=$(awk '/segname __TEXT/{getline; print $2; exit}' "$cmds")
    addr=$(llvm-nm-19 -n "$thin" | awk '$3=="_bundle_main"{print $1}')
    test "$((vmaddr+entryoff))" -eq "$((16#$addr))"
    llvm-strings-19 "$thin" > "$W/strings-$arch"
    for spv in "$R/"*.spv; do sum=$(sha256sum <"$spv"); grep -Fx "${sum%% *}" "$W/strings-$arch"; done
    for symbol in _SDL_GetBasePath _vkCreatePipelineLayout _vkCmdPushConstants _vkCmdDraw; do
        grep -Fx "$symbol" "$E/macho/$arch-TowerVulkanWindow.imports"
    done
    mkdir -p "$E/slices/$arch"
    cp "$sl/"{build.ninja,sample.o.d,TowerVulkanWindow.d} "$E/slices/$arch/"
    ninja -C "$sl" -t commands TowerVulkanWindow > "$E/slices/$arch/commands"
    sed -e 's/^sample.o: //' -e 's/\\ /@SPACE@/g' -e 's/ /\n/g' -e 's/@SPACE@/ /g' "$sl/sample.o.d" | sort > "$E/slices/$arch/inputs"
    { cut -f2 "$W/old/window-inputs.git" | sed "s!^!$ROOT/!"; echo "$ROOT/scaffolding/examples/macos_window/bundle_window.tower"; echo "$W/final/bundle_entry.tower"; } | sort | diff - "$E/slices/$arch/inputs"
done
cp "$W/out/bundle_entry.tower" "$E/"
