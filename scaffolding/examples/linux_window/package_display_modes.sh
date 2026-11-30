#!/usr/bin/env bash
# Assemble the selected-display game with the published dual-backend SDL package.
set -euo pipefail
if [[ $# != 3 ]]; then
    echo "Usage: $0 tower_vulkan_window tower-vulkan-window-b63a32f8-linux-x64.tar.gz NEW-OUTPUT.tar.gz" >&2
    exit 2
fi
game=$(realpath -e -- "$1")
desktop=$(realpath -e -- "$2")
out=$3
if [[ $out != /* ]]; then
    out="$PWD/$out"
fi
umask 022
stage=$(mktemp -d -- "$(dirname -- "$out")/.tower-window.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
cd "$stage"
check() {
    printf '%s  %s\n' "$1" "$2" | sha256sum -c -
}
check 354c643e1d54e42ab975ca7714516b5ae345701dff1c3ab9bd70a8326769d174 "$desktop"
tar -xzf "$desktop"
cd tower-vulkan-window
sha256sum -c SHA256SUMS
install -m 755 -- "$game" tower_vulkan_window
check d35a2ba0871e30ba318e4b2d7f7c852587f9ac320d2f71c2dd45fcc058e804cf tower_vulkan_window
check a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf lib/libSDL3.so.0

cat > README.md <<'README'
# Tower Vulkan Window for Linux x86-64

From the extracted directory run `./open` for the castle in a resizable window.
Use `./open --list-display-modes` to find the ID of the display you want.
Use `./open --display ID --desktop` for fullscreen on that display. For
exclusive mode, put `./open --display ID` before a complete `--exclusive`
line from that display’s offers. Replace ID with the listed number. The last
two numbers in the offer give the refresh rate as a fraction in Hz. List
again after changing displays. Omit `--display ID` for automatic placement.
Add `--frames 120` for a bounded run.

Alt+Enter toggles fullscreen. In a focused floating window B toggles the border.
Use `./open --desktop` for fullscreen at the desktop timing. The compositor
can scale an exclusive drawable to the native output timing. A refused timing
produces a diagnostic. A Wayland disconnect reports `wayland_display_error`
and exits 1. Close a healthy window to quit normally.

The launcher locates the bundled SDL 3.2.24 relative to itself and selects
Wayland or X11. Keep the extracted files together. Use a Vulkan 1.3 driver
with dynamic rendering and presentation support. See DEPENDENCIES.txt for
the system libraries and licenses/ for notices. Run `sha256sum -c SHA256SUMS`
to verify the extracted files.

[Game source and build instructions](https://github.com/TrevorSundberg/tower/blob/ad2b4b0f93eeb95fabbcd442e1fe715f3e643006/scaffolding/examples/tower_vulkan_window.md)
README
find . -type f ! -name SHA256SUMS -print0 | LC_ALL=C sort -z | xargs -0 sha256sum > SHA256SUMS
cd ..
tar --format=gnu --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 -cf - tower-vulkan-window |
    gzip -n -6 > game.tar.gz
# Publish only complete bytes, preserving any existing destination.
ln -T -- game.tar.gz "$out"
sha256sum "$out"
