#!/usr/bin/env bash
# Linux x64 host with LLVM 19 tools and GNU Win64 target libraries.
set -euo pipefail
[[ $# == 1 ]] || { echo "usage: $0 NEW_OUTPUT_DIRECTORY" >&2; exit 2; }
: "${MINGW_SYSROOT:?absolute x86_64-w64-mingw32 sysroot}" "${MINGW_GCC_LIB:?target directory containing libgcc.a and libatomic.a}"
: "${SDL3_ROOT:?extracted SDL3 VC development directory}" "${VULKAN_IMPORT_LIB:?absolute x64 vulkan-1.dll import library}"
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
mkdir -- "$1"
cd "$1"
(cd "$root/bootstrap/linux-x64" && sha256sum --check --quiet SHA256SUMS)
# Tower owns mainCRTStartup. MinGW's __main needs the CRT atexit import.
printf 'LIBRARY msvcrt.dll\nEXPORTS\n atexit\n' > atexit.def
llvm-dlltool -m i386:x86-64 -d atexit.def -l atexit.lib
LINK=/timestamp:0 "$root/bootstrap/linux-x64/towerc" "$here/tower_vulkan_window_win64.tower" \
    --jobs 1 --emit exe --target x86_64-w64-windows-gnu --foundation "$root/scaffolding/foundation.tower" \
    --sysroot "$MINGW_SYSROOT" --linker lld-link --link "$SDL3_ROOT/lib/x64/SDL3.lib" --link "$VULKAN_IMPORT_LIB" \
    --link "$PWD/atexit.lib" --link "$MINGW_SYSROOT/lib/libmsvcrt.a" --link "$MINGW_SYSROOT/lib/libkernel32.a" \
    --link "$MINGW_GCC_LIB/libgcc.a" --link "$MINGW_GCC_LIB/libatomic.a" \
    --depfile "$PWD/tower_vulkan_window.d" -o "$PWD/tower_vulkan_window.exe"
cp "$SDL3_ROOT/lib/x64/SDL3.dll" .
cp "$SDL3_ROOT/LICENSE.txt" SDL3-LICENSE.txt
