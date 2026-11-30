#!/bin/bash
set -euo pipefail
# Run at reconstructed source root. W holds unpacked receipt directories.
W=${W:-$PWD/.qual}
L="$W/linux/Tower shaders"
B="$W/win"
D="$W/old/Tower shader demo"
E="$W/evidence"
export PATH="/usr/lib/llvm-19/bin:$PATH"
export MINGW_SYSROOT="$B/sdk/usr/x86_64-w64-mingw32" MINGW_GCC_LIB="$B/sdk/usr/lib/gcc/x86_64-w64-mingw32/12-posix" SDL3_ROOT="$B/sdl3" VULKAN_IMPORT_LIB="$B/vulkan/vulkan-1.lib"
(cd "$D" && sha256sum -c --quiet SHA256SUMS)
(cd "$L" && sha256sum -c --quiet SHA256SUMS)
: > "$E/closure.tsv"
while IFS= read -r rel; do
    target=scaffolding/$rel
    if [[ $rel == runtime-host-linux-x64.ll ]]; then target=bootstrap/linux-x64/share/tower/$rel; fi
    before=$(git hash-object "$L/window_source/$rel")
    after=$(git hash-object "$target")
    case "$rel" in
        examples/tower_vulkan_window.tower) test "$after" = 182cf59fc08d4138c207c48eefa018d8c2c67edb ;;
        examples/shader_fragment/window_pipeline.tower) test "$after" = dbf7d736d97817a46aadc5f9953a4ac5ac87651b ;;
        *) test "$before" = "$after" ;;
    esac
    printf '%s\t%s\t%s\n' "$before" "$after" "$target" >> "$E/closure.tsv"
    if [[ $target == scaffolding/* ]]; then install -Dm644 "$target" "$B/source/$target"; fi
done < <(cd "$L/window_source" && find . -type f -printf '%P\n' | LC_ALL=C sort)
test "$(wc -l < "$E/closure.tsv")" -eq 41
cp "$D/SDL3.dll" "$SDL3_ROOT/lib/x64/"
cp "$D/SDL3-LICENSE.txt" "$SDL3_ROOT/LICENSE.txt"
bash -x "$B/source/scaffolding/examples/build_vulkan_window_win64.sh" "$W/result"
