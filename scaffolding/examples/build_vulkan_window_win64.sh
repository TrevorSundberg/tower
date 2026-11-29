#!/usr/bin/env bash
# Linux x64 host with LLVM 19 tools and GNU Win64 target libraries.
set -euo pipefail
if [[ $# != 1 && ! ( $# == 2 && $2 == --generated-draw ) ]]; then
    echo "usage: $0 NEW_OUTPUT_DIRECTORY [--generated-draw]" >&2
    exit 2
fi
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
win_compiler=$root/bootstrap/linux-x64/towerc
draw=$here/vulkan_generated_draw
if [[ ${2:-} == --generated-draw ]]; then
    source "$draw/build_env"
    win_compiler=$tc
fi
link_executable() {
    local source=$1 name=$2
    shift 2
    LINK=/timestamp:0 "$win_compiler" "$source" --jobs 1 --emit exe --target x86_64-w64-windows-gnu \
        --foundation "$root/scaffolding/foundation.tower" --sysroot "$MINGW_SYSROOT" --linker lld-link "$@" \
        --link "$PWD/atexit.lib" --link "$MINGW_SYSROOT/lib/libmsvcrt.a" --link "$MINGW_SYSROOT/lib/libkernel32.a" \
        --link "$MINGW_GCC_LIB/libgcc.a" --link "$MINGW_GCC_LIB/libatomic.a" \
        --depfile "$PWD/$name.d" -o "$PWD/$name.exe"
}
link_executable "$here/tower_vulkan_window_win64.tower" tower_vulkan_window \
    --link "$SDL3_ROOT/lib/x64/SDL3.lib" --link "$VULKAN_IMPORT_LIB"
cp "$SDL3_ROOT/lib/x64/SDL3.dll" .
cp "$SDL3_ROOT/LICENSE.txt" SDL3-LICENSE.txt
if [[ ${2:-} == --generated-draw ]]; then
    link_executable "$draw/check_frames_win64.tower" check_frames --link "$MINGW_SYSROOT/lib/libmingwex.a" --link "$MINGW_SYSROOT/lib/libmingw32.a"
    out=$PWD
    mkdir host
    cd host
    runtime=$(dirname "$tc")/share/tower/runtime-host-linux-x64.ll
    source "$draw/build_inputs"
    for shape in clear triangle; do
        ./fixture "$shape" 720 450 > "$out/large-$shape.rgba"
        ./fixture "$shape" 511 293 > "$out/small-$shape.rgba"
    done
    cp count.spv triangle.spv draw_color.spv initial.bin inputs.bin color.bin zero.bin three.bin "$draw/run.cmd" "$out/"
fi
