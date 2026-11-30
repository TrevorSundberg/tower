#!/usr/bin/env bash
set -euxo pipefail
. build/public-env
for arch in arm64 x86_64; do
    cpu=$arch
    if [[ $arch == x86_64 ]]; then cpu=x64; fi
    sl=$PWD/build/review/slices/$arch
    runtime="$PWD/build/native/share/tower/runtime-macos-$cpu.ll"
    ninja -C "$sl" -j1 TowerVulkanWindow
    for f in "$sl/sample.o" "$sl/runtime.o" "$sdk/libSystem.tbd" "$sdk/macOS/lib/libvulkan.1.dylib" "$sdk/SDL3.framework/SDL3" "$runtime"; do
        before=$(sha256sum "$sl/TowerVulkanWindow")
        touch "$f"
        ninja -C "$sl" -j1 sample.o | grep -F 'no work to do'
        log=$(ninja -C "$sl" -j1 TowerVulkanWindow)
        echo "$log"
        test "$(grep -c 'LINK ' <<<"$log")" = 1
        ninja -C "$sl" -j1 TowerVulkanWindow | grep -F 'no work to do'
        test "$(sha256sum "$sl/TowerVulkanWindow")" = "$before"
    done
done
