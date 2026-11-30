#!/usr/bin/env bash
# Run from the reviewed Tower source checkout. Requires Debian x64 and LLVM 19.
set -euo pipefail
packet=$(cd "$(dirname "$0")" && pwd)
root=$PWD
work=${1:?absolute new build directory}
[[ $work == /* ]]
mkdir "$work"
mkdir -p "$work/sdk" "$work/sdl/lib/x64"
export PATH=/usr/lib/llvm-19/bin:$PATH
export SDL3_ROOT=$work/sdl MINGW_SYSROOT=$work/sdk/usr/x86_64-w64-mingw32
export MINGW_GCC_LIB=$work/sdk/usr/lib/gcc/x86_64-w64-mingw32/12-posix
export VULKAN_IMPORT_LIB=$packet/rebuild_inputs/vulkan-1.lib
cd "$work"
while read -r url filename bytes hash; do
    url=${url#\'}; url=${url%\'}
    curl --fail --location --silent --show-error "${url/http:/https:}" -o "$filename"
    echo "${hash#SHA256:}  $filename" | sha256sum -c
    case "$filename" in
        mingw-*) paths=(./usr/x86_64-w64-mingw32/lib/lib{msvcrt,kernel32,wtsapi32,user32,gdi32}.a);;
        gcc-*) paths=(./usr/lib/gcc/x86_64-w64-mingw32/12-posix/lib{gcc,atomic}.a);;
        *) echo "unexpected package $filename" >&2; exit 1;;
    esac
    dpkg-deb --fsys-tarfile "$filename" | tar xf - -C sdk "${paths[@]}"
done < "$packet/packages.txt"
echo "ee2066dc0abd062f47437a30b85e54f767d0f5bc88b048c30f6ed430077b4c91  $root/docs/evidence/windows-display-modes.zip" | sha256sum -c
unzip -p "$root/docs/evidence/windows-display-modes.zip" windows/SDL3.dll > "$SDL3_ROOT/lib/x64/SDL3.dll"
unzip -p "$root/docs/evidence/windows-display-modes.zip" windows/SDL3-LICENSE.txt > "$SDL3_ROOT/LICENSE.txt"
cp "$packet/rebuild_inputs/SDL3.lib" "$SDL3_ROOT/lib/x64/"
bash "$root/scaffolding/examples/build_vulkan_window_win64.sh" "$work/output" --display-probe
for name in tower_vulkan_window.exe window_probe.exe; do unzip -p "$root/docs/evidence/windows-display-placement.zip" "$name" | cmp - "$work/output/$name"; done
echo 'Both PEs match the dispatch archive'
