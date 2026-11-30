#!/usr/bin/env bash
set -euxo pipefail
. build/public-env
e=$PWD/build/evidence
app="$PWD/build/review-app/Tower Vulkan Window.app"
resources="$app/Contents/Resources"
diff -qr "$sdk/SDL3.framework" "$app/Contents/Frameworks/SDL3.framework"
diff -qr "$sdk/notices" "$resources/Notices"
cmp "$sdk/macOS/lib/libvulkan.1.dylib" "$app/Contents/Frameworks/libvulkan.1.dylib"
cmp "$sdk/macOS/lib/libMoltenVK.dylib" "$app/Contents/Frameworks/libMoltenVK.dylib"
cmp "$sdk/Applications/vkcube.app/Contents/Resources/vulkan/icd.d/MoltenVK_icd.json" "$resources/vulkan/icd.d/MoltenVK_icd.json"
for module in "$resources/"*.spv "$resources/generated_draw/"*.spv; do
    spirv-val --target-env vulkan1.1 "$module"
    subdir=$(basename "$(dirname "$module")")
    spirv-dis "$module" -o "$e/$subdir-$(basename "$module").dis"
    name=$(basename "$module" .spv)
    src=scaffolding/examples/shader_fragment
    if [[ $subdir == generated_draw ]]; then src=scaffolding/examples/shader_indirect/shaders; fi
    cmp "$src/$name.tower" "${module%.spv}.tower"
done
(cd "$app" && find . -type f -print0 | sort -z | xargs -0 sha256sum) >"$e/app-files.sha256"
(cd "$app" && find . -type l -printf '%p -> %l\n' | sort) >"$e/app-symlinks"
for arch in arm64 x86_64; do
    thin="$PWD/build/tmp/$arch"
    llvm-lipo-19 "$app/Contents/MacOS/TowerVulkanWindow" -thin "$arch" -output "$thin"
    cmds="$e/macho/$arch-TowerVulkanWindow.commands"
    entryoff=$(awk '/cmd LC_MAIN/{p=1} p && /entryoff/{print $2; exit}' "$cmds")
    vmaddr=$(awk '/segname __TEXT/{getline; print $2; exit}' "$cmds")
    addr=$(llvm-nm-19 -n "$thin" | awk '$3=="_bundle_main"{print $1}')
    test "$((vmaddr+entryoff))" -eq "$((16#$addr))"
    grep -F 'minos 12.0' "$cmds"
    strings "$thin" >"$PWD/build/tmp/$arch-strings"
    for module in "$resources/"*.spv "$resources/generated_draw/"*.spv; do
        sum=$(sha256sum <"$module")
        grep -Fx "${sum%% *}" "$PWD/build/tmp/$arch-strings"
    done
    for symbol in _SDL_GetBasePath _vkCmdDispatch _vkCmdDrawIndirect _vkCmdPushConstants _vkCmdCopyImageToBuffer _vkWaitForFences _vkQueuePresentKHR _fseek; do
        grep -Fx "$symbol" "$e/macho/$arch-TowerVulkanWindow.imports"
    done
    sl=build/review/slices/$arch
    mkdir -p "$e/slices/$arch"
    cp "$sl/"{build.ninja,sample.o.d,TowerVulkanWindow.d} "$e/slices/$arch/"
    ninja -C "$sl" -t commands TowerVulkanWindow >"$e/slices/$arch/commands"
done
