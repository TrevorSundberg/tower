#!/usr/bin/env bash
# Assemble the qualified vertex-color window and shader stages with the published dual-backend SDL.
set -euo pipefail
if [[ $# != 3 ]]; then
    echo "Usage: $0 THREE-QUARTER-BUILD-DIRECTORY tower-vulkan-window-5824adeb-linux-x64.tar.gz NEW-OUTPUT.tar.gz" >&2
    exit 2
fi
recipe=$(cd -- "$(dirname -- "$0")" && pwd)
sample=$(realpath -e -- "$1")
desktop=$(realpath -e -- "$2")
out=$(realpath -m -- "$3")
umask 022
stage=$(mktemp -d -- "$(dirname -- "$out")/.vertex-color.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
cd "$stage"
printf '%s  %s\n' \
    b6ea92cce51b12a91f20e74f3f84d36283c25564ac6009deb7c943945b03b5f5 "$desktop" | sha256sum -c -
tar -xzf "$desktop" tower-vulkan-window/{lib,licenses}
pkg=tower-vertex-color
mkdir "$pkg"
cp -- "$sample"/{tower_vulkan_window,run,vertex.spv,fragment.spv,perspective_vertex.spv,smooth_fragment.spv,three_quarter_fragment.spv} "$pkg/"
(cd "$pkg" && sha256sum -c "$recipe/window.sha256")
mv tower-vulkan-window/{lib,licenses} "$pkg/"
install -m 755 "$recipe/open" "$pkg/open"
install -m 644 "$recipe/README.md" "$pkg/README.md"
(
    cd "$pkg"
    find . -type d -exec chmod 755 {} +
    find . -type f -exec chmod 644 {} +
    chmod 755 open run tower_vulkan_window
    find . -type f ! -name SHA256SUMS -print0 | LC_ALL=C sort -z | xargs -0 sha256sum > SHA256SUMS
)
tar --format=gnu --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 -cf - "$pkg" |
    gzip -n -6 > release.tar.gz
ln -T -- release.tar.gz "$out"
sha256sum -- "$out"
