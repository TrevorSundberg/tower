#!/usr/bin/env bash
# Linux x64 host with LLVM 19 tools and GNU Win64 target libraries.
set -euo pipefail
if [[ $# != 1 && ! ( $# == 2 && $2 =~ ^(--generated-draw|--bound-vertex|--perspective|--three-quarter|--display-probe)$ ) ]]; then
    echo "usage: $0 NEW_OUTPUT_DIRECTORY [--generated-draw|--bound-vertex|--perspective|--three-quarter|--display-probe]" >&2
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

if [[ ${2:-} == --bound-vertex || ${2:-} == --perspective || ${2:-} == --three-quarter || ${2:-} == --display-probe ]]; then
    probe=window_probe
    if [[ $2 != --display-probe ]]; then probe=vertex_window_probe; fi
    link_executable "$draw/window_probe.tower" "$probe" --link "$SDL3_ROOT/lib/x64/SDL3.lib" \
        --link "$MINGW_SYSROOT/lib/libwtsapi32.a" --link "$MINGW_SYSROOT/lib/libuser32.a" --link "$MINGW_SYSROOT/lib/libgdi32.a"
fi
if [[ ${2:-} == --bound-vertex ]]; then
    source "$draw/build_env"
    "$tc" "$here/shader_vertex_color/vertex.tower" --target vulkan1.1 --shader-stage vertex --entry vertex -o vertex.spv --depfile vertex.d
    "$tc" "$here/shader_indirect/shaders/flat_fragment.tower" --target vulkan1.1 --shader-stage fragment --entry pixel -o fragment.spv --depfile fragment.d
    for module in vertex fragment; do spirv-val --target-env vulkan1.1 "$module.spv"; done
    sha256sum --check <<'HASHES'
5bcb21a74b862fe326274d4e22037deb10767225887ad22cae506354981adef7  vertex.spv
cd6708d5765719ac37ee7e2b838c243b1fc0ac23f5c6f453481e686059b6e447  fragment.spv
HASHES
fi
if [[ ${2:-} == --perspective || ${2:-} == --three-quarter ]]; then
    source "$draw/build_env"
    sample=$here/shader_vertex_color
    fragment=smooth_fragment
    source_file=$sample/smooth_fragment.tower
    entry=pixel
    if [[ $2 == --three-quarter ]]; then
        fragment=three_quarter_fragment
        source_file=$sample/literal_factors.tower
        entry=three_quarters
    fi
    "$tc" "$sample/smooth_vertex.tower" --target vulkan1.1 --shader-stage vertex --entry perspective -o perspective_vertex.spv --depfile perspective_vertex.d
    "$tc" "$source_file" --target vulkan1.1 --shader-stage fragment --entry "$entry" -o "$fragment.spv" --depfile "$fragment.d"
    for module in perspective_vertex "$fragment"; do
        spirv-val --target-env vulkan1.1 "$module.spv"
        grep -F "  $module.spv" "$sample/linux/window.sha256" | sha256sum --check
    done
fi
