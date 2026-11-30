#!/usr/bin/env bash
# Assemble the mode-list game with the published Wayland/X11 desktop package.
set -euo pipefail
if [[ $# != 3 ]]; then
    echo "Usage: $0 tower_vulkan_window tower-vulkan-window-5824adeb-linux-x64.tar.gz NEW-OUTPUT.tar.gz" >&2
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
check b6ea92cce51b12a91f20e74f3f84d36283c25564ac6009deb7c943945b03b5f5 "$desktop"
tar -xzf "$desktop"
cd tower-vulkan-window
sha256sum -c SHA256SUMS
install -m 755 -- "$game" tower_vulkan_window
check 260958436e72cd134dfe1b92147870cab855ea1d6a375d270286f2f548dbe664 tower_vulkan_window
check a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf lib/libSDL3.so.0

cat > README.md <<'README'
# Tower Vulkan Window for Linux x86-64

From the extracted directory run `./open` for the castle in a resizable window.
Use `./open --list-display-modes` to list the timings on your desktop. Copy a
whole `--exclusive` line for the display where the window will open and put
`./open` before it. For example, if your list includes that exact timing, run
`./open --exclusive 800 600 60000 1000`. The last two numbers are the numerator
and denominator of the refresh rate in Hz. Add `--frames 120` for a bounded run.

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

[Game source and build instructions](https://github.com/TrevorSundberg/tower/blob/b111f81d2c38e57f621a60f6930fabac9701998e/scaffolding/examples/tower_vulkan_window.md)
README
sed -i "s/libvulkan.so.1, libc.so.6/libvulkan.so.1, libatomic.so.1, libc.so.6/" DEPENDENCIES.txt
find . -type f ! -name SHA256SUMS -print0 | LC_ALL=C sort -z | xargs -0 sha256sum > SHA256SUMS
cd ..
tar --format=gnu --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 -cf - tower-vulkan-window |
    gzip -n -6 > game.tar.gz
# Publish only complete bytes, preserving any existing destination.
ln -T -- game.tar.gz "$out"
sha256sum "$out"
