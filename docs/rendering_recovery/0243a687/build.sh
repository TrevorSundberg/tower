#!/bin/bash
set -euo pipefail
r=$(realpath "$1")
p="$r/game/Tower shaders"
lib="$r/sys/usr/lib/x86_64-linux-gnu"
export LD_LIBRARY_PATH="$lib"
while read -r original supplied path; do
 rel=${path#scaffolding/}
 [[ $rel != bootstrap/* ]] || rel=runtime-host-linux-x64.ll
 file="$p/window_source/$rel"
 git -C "$r/source" show "HEAD:$path" >"$file"
 hash=$(git hash-object "$file")
 test "$hash" = "$(git -C "$r/source" rev-parse "HEAD:$path")"
 printf '%s\t%s\n' "$hash" "$path"
done <"$r/8e/closure.tsv" >"$r/evidence/build-inputs.tsv"
s="$p/window_source"
cd "$r/build"
"$p/towerc" "$s/examples/tower_vulkan_window.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower" --emit llvm-optimized --depfile window.d -o window.ll
llc-19 -relocation-model=pic -function-sections -data-sections -filetype=obj window.ll -o window.o
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_reallocate,tower_trap,tower_print,tower_strict_float_binary,tower_strict_float_from_integer "$s/runtime-host-linux-x64.ll" -o runtime.bc
llc-19 -relocation-model=pic -function-sections -data-sections -filetype=obj runtime.bc -o runtime.o
x86_64-linux-gnu-ld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 --gc-sections -Map=window.map /usr/lib/x86_64-linux-gnu/Scrt1.o window.o runtime.o "$p/lib/libSDL3.so.0" "$lib/libvulkan.so.1" /usr/lib/x86_64-linux-gnu/libatomic.so.1 /usr/lib/x86_64-linux-gnu/libc.so.6 -o "$p/tower_vulkan_window"
sha256sum "$p/tower_vulkan_window" "$p/towerc" "$p/lib/libSDL3.so.0" "$p/"*.spv
