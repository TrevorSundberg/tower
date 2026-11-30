#!/usr/bin/env bash
# Package the published Wayland disconnect repair using the two retained receipts.
set -euo pipefail
if [[ $# != 3 ]]; then
    echo "Usage: $0 191ce3a0-evidence.tar.gz 9f88ff3c-evidence.tar.gz NEW-OUTPUT.tar.gz" >&2
    exit 2
fi
fix=$(realpath -e -- "$1")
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
tar -xOzf "$desktop" ./tower-vulkan-window-linux-x64.tar.gz > historical.tar.gz
check aa2721beeec392478223d8fb9fd0b080bfc0365a6598e8c3bda208df36e0c052 historical.tar.gz
tar -xzf historical.tar.gz
cd tower-vulkan-window
sha256sum -c SHA256SUMS
tar -xOzf "$fix" ./binaries/sealed > tower_vulkan_window
check 8cd580dd776e2795d74f4693ce4555bea25133b7da9e1d2ff1b375f242a3571e tower_vulkan_window
check a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf lib/libSDL3.so.0

cat >> README.md <<'README'

Alt+Enter toggles fullscreen. In a focused, floating window B toggles the
border. If the Wayland compositor disconnects, the game reports
`wayland_display_error` with the display errno and exits 1.

The executable is the sealed Linux build from Tower rendering job
191ce3a0-08fa-4f20-adc5-8d8142bcf152. Its 44 Tower inputs match published
main 5824adebae29e6a03c692e71f21feee9bfba92d5. The launcher, SDL and notices
come from the desktop archive in job 9f88ff3c-82fe-4393-bf9d-2b31ef6ca3f2.
The upstream SDL3-3.2.24.tar.gz source SHA-256 is
81cc0fc17e5bf2c1754eeca9af9c47a76789ac5efdd165b3b91cbbe4b90bfb76.
[Game source](https://github.com/TrevorSundberg/tower/blob/5824adebae29e6a03c692e71f21feee9bfba92d5/scaffolding/examples/tower_vulkan_window.tower)
and [disconnect repair](https://github.com/TrevorSundberg/tower/commit/4ef73f5673af3bc1e2051b97f231644ee928965e).
README
cat > DEPENDENCIES.txt <<'DEPS'
Linux x86-64. The game requests /lib64/ld-linux-x86-64.so.2. Both ELFs
import glibc symbols through GLIBC_2.34. Use a compatible glibc desktop
with /bin/sh and dirname for the launcher.

Direct ELF dependencies
  tower_vulkan_window    libSDL3.so.0 (bundled), libvulkan.so.1, libc.so.6
  lib/libSDL3.so.0       libm.so.6, libgbm.so.1, libc.so.6

Supply the distribution packages for the Vulkan loader, GBM and their
dependencies, a Vulkan 1.3 ICD with dynamic rendering and a graphics queue
that can present to your running desktop. Keep the lib directory next to open.

Display libraries loaded by name, according to the active SDL backend
  X11       libX11.so.6, libXext.so.6
            SDL can also load libXcursor.so.1, libXfixes.so.3, libXi.so.6,
            libXrandr.so.2 and libXss.so.1 for available X11 features.
  Wayland   libwayland-client.so.0, libwayland-cursor.so.0,
            libwayland-egl.so.1 and libxkbcommon.so.0.
            The compositor must support xdg-shell. For libdecor decorations
            supply libdecor-0.so.0 and a compatible decoration plugin.
            SDL can also use its direct xdg-shell path.
DEPS
find . -type f ! -name SHA256SUMS -print0 | LC_ALL=C sort -z | xargs -0 sha256sum > SHA256SUMS
cd ..
tar --format=gnu --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 -cf - tower-vulkan-window |
    gzip -n -6 > game.tar.gz
# Publish only complete bytes, preserving any existing destination.
ln -T -- game.tar.gz "$out"
sha256sum "$out"
