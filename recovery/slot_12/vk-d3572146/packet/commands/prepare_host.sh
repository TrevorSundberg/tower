#!/usr/bin/env bash
# Reproduce the host-12 private SDK on Debian bookworm amd64 from its apt metadata.
# Requires a fresh /tmp/tower12, the NVIDIA device/driver mounts and this bundle.
set -euxo pipefail
artifact=$(cd "$(dirname "$0")" && pwd)
scratch=/tmp/tower12
mkdir "$scratch"
mkdir -p "$scratch"/{debs,sysroot,build,logs,empty}
mkdir -m 700 "$scratch/runtime"
cp "$artifact/host.env" "$scratch/env"
cd "$scratch/debs"
mapfile -t packages < "$artifact/deb-versions.txt"
apt-get download "${packages[@]}"
sha256sum -c "$artifact/deb-sha256.txt"
for package in ./*.deb; do dpkg-deb -x "$package" ../sysroot; done
lib="$scratch/sysroot/usr/lib/x86_64-linux-gnu"
for name in libc.so.6 libgcc_s.so.1 libm.so.6; do ln -s "/usr/lib/x86_64-linux-gnu/$name" "$lib/$name"; done
sed "s|/usr/lib/x86_64-linux-gnu/libvulkan_lvp.so|$lib/libvulkan_lvp.so|" \
    "$scratch/sysroot/usr/share/vulkan/icd.d/lvp_icd.x86_64.json" > "$scratch/lvp.json"
