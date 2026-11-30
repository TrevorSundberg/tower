#!/usr/bin/env bash
# From the Tower worktree root, with raw packet files in build/list_display_modes/evidence.
set -eu -o pipefail
d=$PWD/build/list_display_modes
mkdir -p "$d"/{deps,pkgs,xdg}
chmod 700 "$d/xdg"
cp "$d/evidence/env.sh" "$d/env.sh"
. "$d/env.sh"
curl -fLsS https://raw.githubusercontent.com/TrevorSundberg/tower/6c6b5e80bb2d364323cd10c2c24c30c2442ab0ae/downloads/tower-vulkan-window-5824adeb-linux-x64.tar.gz -o "$d/pkgs/sdl.tar.gz"
(cd "$d/pkgs" && echo 'b6ea92cce51b12a91f20e74f3f84d36283c25564ac6009deb7c943945b03b5f5  sdl.tar.gz' | sha256sum -c -)
tar -xzf "$d/pkgs/sdl.tar.gz" -C "$deps"
(cd "$deps/tower-vulkan-window" && sha256sum -c --quiet SHA256SUMS)
# Use the package/version selections from the host's recorded Debian bookworm indexes.
(cd "$d/pkgs"; awk '/^\x27http/ {split($2,a,"_");gsub(/%3[aA]/,":",a[2]);print a[1]"="a[2]}' "$ev/apt-plan.txt" "$ev/image-tools-plan.txt" | xargs apt-get download)
for f in "$d"/pkgs/*.deb; do dpkg-deb -x "$f" "$deps"; done
sed "s|/usr/lib/x86_64-linux-gnu/libvulkan_lvp.so|$lib/libvulkan_lvp.so|" "$deps/usr/share/vulkan/icd.d/lvp_icd.x86_64.json" > "$d/lvp.json"
cp "$ev/bin/base-game" "$d/before"
