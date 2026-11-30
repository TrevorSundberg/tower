#!/usr/bin/env bash
set -euxo pipefail
. .work/paths
out=$W/final
archive=Tower-Shader-Window-macOS-universal.tar.gz
xargs -d '\n' sha256sum < "$E/closure.txt" > "$E/frozen.sha256"
(cd "$D" && sha256sum -c --quiet SHA256SUMS)
for kind in cold reuse; do
    /usr/bin/time -f '%e %U %S %M' -o "$E/final-$kind.time" "$PKG" "$out" "${ARGS[@]}" "$D" > "$E/final-$kind.log" 2>&1
    sha256sum -c --quiet "$E/frozen.sha256"
    if [[ $kind == cold ]]; then cp "$out/$archive" "$E/"; else cmp "$E/$archive" "$out/$archive"; fi
done
# The previous output lives at .work/out; its generated entry must agree.
cmp "$out/bundle_entry.tower" "$W/out/bundle_entry.tower"
for arch in arm64 x86_64; do cmp "$out/slices/$arch/TowerVulkanWindow" "$W/out/slices/$arch/TowerVulkanWindow"; done
mkdir -p "$W/result"
tar -xf "$E/$archive" -C "$W/result"
bash "$MAC/audit.sh" "$W/result/Tower Vulkan Window.app" "$E/macho" > "$E/audit.log" 2>&1
