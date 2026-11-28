#!/usr/bin/env bash
# Build the SDL-independent Win64 DLL, import library and USER32 test client.
set -euo pipefail
[[ $# == 1 ]] || { echo "usage: $0 NEW_OUTPUT_DIRECTORY" >&2; exit 2; }
: "${MINGW_SYSROOT:?absolute x86_64-w64-mingw32 sysroot}" "${MINGW_GCC_LIB:?target directory containing libgcc.a and libatomic.a}"
: "${VULKAN_IMPORT_LIB:?absolute x64 vulkan-1.dll import library}"
v=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$v/../../../.." && pwd)
compiler=$root/bootstrap/linux-x64/towerc
runtime=$root/bootstrap/linux-x64/share/tower/runtime-windows-x64.ll
mkdir -- "$1"
cd "$1"
(cd "$root/bootstrap/linux-x64" && sha256sum --check --quiet SHA256SUMS)
# Match the published runtime's IR triple, then emit COFF for the MinGW link.
"$compiler" "$v/presentation_c.tower" --library --emit llvm-optimized --jobs 1 \
    --target x86_64-pc-windows-msvc --foundation "$root/scaffolding/foundation.tower" --depfile presenter.d -o presenter.ll
llvm-link presenter.ll "$runtime" -o presenter.bc
api=tower_vk_create_present_instance_v1,tower_vk_attach_surface_v1,tower_vk_present_clear_v1,tower_vk_detach_surface_v1
api+=,tower_vk_choose_present_mode_v1,tower_vk_present_wait_one_v1
opt -passes=internalize,globaldce -internalize-public-api-list="$api" presenter.bc -o api.bc
llc -mtriple=x86_64-w64-windows-gnu -filetype=obj api.bc -o api.obj
lib=$MINGW_SYSROOT/lib
lld-link /dll /noentry /nodefaultlib /machine:x64 /timestamp:0 /out:tower_presentation.dll \
    /implib:tower_presentation.lib /map:presentation.map /export:tower_vk_create_present_instance_v1,@2 \
    /export:tower_vk_attach_surface_v1,@1 /export:tower_vk_present_clear_v1,@4 /export:tower_vk_detach_surface_v1,@3 \
    /export:tower_vk_choose_present_mode_v1,@5 /export:tower_vk_present_wait_one_v1,@6 \
    api.obj "$VULKAN_IMPORT_LIB" "$lib/libmsvcrt.a" "$lib/libkernel32.a" "$MINGW_GCC_LIB/libgcc.a"
LINK=/timestamp:0 "$compiler" "$v/win32_owner_checks.tower" --jobs 1 --emit exe --target x86_64-w64-windows-gnu \
    --foundation "$root/scaffolding/foundation.tower" --sysroot "$MINGW_SYSROOT" --linker lld-link \
    --link "$PWD/tower_presentation.lib" --link "$VULKAN_IMPORT_LIB" --link "$lib/libuser32.a" \
    --link "$lib/libmsvcrt.a" --link "$lib/libkernel32.a" --link "$MINGW_GCC_LIB/libgcc.a" \
    --link "$MINGW_GCC_LIB/libatomic.a" --depfile "$PWD/win32_owner.d" -o "$PWD/win32_owner.exe"
