#!/usr/bin/env bash
# Prepare the pinned public SDK inputs and ad-hoc signing tool on Linux x64.
set -euo pipefail
if [[ $# != 1 ]]; then echo "Usage: $0 NEW_INPUT_DIRECTORY" >&2; exit 2; fi
here=$(cd "$(dirname "$0")" && pwd)
mkdir "$1"
cd "$1"
out=$PWD
work=$(mktemp -d "$out/.downloads-XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
cd "$work"
curl -fLsS --retry 2 -o SDL3-3.2.24.dmg https://github.com/libsdl-org/SDL/releases/download/release-3.2.24/SDL3-3.2.24.dmg
# The SDK download dominates a cold handoff. Check a private copy on
# every run, and publish only a complete, verified archive to the cache.
(
    pin=a65c707cf0a32bf8c2ca6b9af1985b7af61dbadfc19b352dae51a323f3a547a6
    cache=${XDG_CACHE_HOME:-$HOME/.cache}/tower/macos-inputs
    mkdir -p "$cache"
    if [[ -f $cache/$pin ]]; then
        cp -- "$cache/$pin" vulkansdk.zip
    else
        curl -fLsS --retry 2 --retry-all-errors -o vulkansdk.zip https://sdk.lunarg.com/sdk/download/1.4.363.1/mac/vulkansdk-macos-1.4.363.1.zip
    fi
    printf '%s  vulkansdk.zip\n' "$pin" | sha256sum --check
    if [[ ! -f $cache/$pin ]]; then
        pending=$(mktemp "$cache/.download-XXXXXXXX")
        trap 'rm -f -- "$pending"' EXIT
        cp -- vulkansdk.zip "$pending"
        mv -T -- "$pending" "$cache/$pin"
    fi
)
curl -fLsS --retry 2 -o libSystem.tbd https://raw.githubusercontent.com/ziglang/zig/0.14.1/lib/libc/darwin/libSystem.tbd
url=https://github.com/indygreg/apple-platform-rs/releases/download/apple-codesign/0.29.0
asset=apple-codesign-0.29.0-x86_64-unknown-linux-musl.tar.gz
curl -fLsS --retry 2 -o rcodesign.tar.gz "$url/$asset"
sha256sum -c <<'SUMS'
b3f04a27f26f759c54bd3ffaeb9bf9a9419944fff4685e3e7a02e29bf6a06a54  SDL3-3.2.24.dmg
cdb2217019505764ef1c0ede11f4702e5cbc8900aae7759bd08aed08ba5e6b33  libSystem.tbd
dbe85cedd8ee4217b64e9a0e4c2aef92ab8bcaaa41f20bde99781ff02e600002  rcodesign.tar.gz
SUMS
mv libSystem.tbd "$out/"
mkdir "$out/bin"
tar -xzf rcodesign.tar.gz -C "$out/bin" --strip-components=1 --wildcards '*/rcodesign'
7zz x -y -osdl SDL3-3.2.24.dmg 'SDL3/SDL3.xcframework/macos-arm64_x86_64/*'
mv sdl/SDL3/SDL3.xcframework/macos-arm64_x86_64/SDL3.framework "$out/"
7zz x -so vulkansdk.zip 'vulkansdk-macOS-1.4.363.1.app/Contents/Resources/installer.dat' >installer.dat
# In this exact installer, the second embedded 7z component is the SDK.
dd if=installer.dat of=SDK.7z bs=1M iflag=skip_bytes,count_bytes skip=2021751 count=356991363 status=none
7zz x -y "-o$out" SDK.7z 'macOS/lib/libvulkan.1.4.363.dylib' 'macOS/lib/libvulkan.1.dylib' \
    'macOS/lib/libMoltenVK.dylib' 'Applications/vkcube.app/Contents/Resources/vulkan/icd.d/MoltenVK_icd.json'
"$here/fetch_notices.sh" "$out/SDL3.framework" "$out/notices"
