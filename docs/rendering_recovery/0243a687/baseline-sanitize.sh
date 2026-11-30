#!/bin/bash
set -euo pipefail
r=$(realpath "$1"); p="$r/game/Tower shaders"; s=/usr/lib/x86_64-linux-gnu
rt=/usr/lib/llvm-19/lib/clang/19/lib/linux
export LD_LIBRARY_PATH="$r/sys/usr/lib/x86_64-linux-gnu"
cd "$r/baseline-build"
for kind in asan; do
 d="$r/sanitized/baseline$kind"; mkdir -p "$d"; cp -a "$p"/{open,open_fragment,triangle.spv,color.spv,lib} "$d/"
 pass=(-passes=forceattrs,asan -force-attribute=sanitize_address -asan-globals-live-support=0)
 if [[ $kind == tsan ]]; then pass=('-passes=forceattrs,tsan-module,function(tsan)' -force-attribute=sanitize_thread -tsan-handle-cxx-exceptions=false); fi
 for mod in window runtime; do
   input="$mod.ll"; [[ $mod != runtime ]] || input=runtime.bc
   opt-19 "${pass[@]}" -S "$input" -o "$mod.$kind.ll"
   llc-19 -relocation-model=pic -function-sections -data-sections -filetype=obj "$mod.$kind.ll" -o "$mod.$kind.o"
 done
 awk -v s="$kind" '/^define /{on=($0~/tower.fn.run_window_frames/)} on && (/^define / || $0~("__"s"_") || /SDL_GetCurrentVideoDriver/){print}' "window.$kind.ll" >"$r/evidence/baseline$kind.instrumentation"
 rg -q "__${kind}_" "$r/evidence/baseline$kind.instrumentation"
 x86_64-linux-gnu-ld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 --gc-sections "$s/Scrt1.o" "$s/crti.o" "window.$kind.o" "runtime.$kind.o" "$rt/libclang_rt.$kind-x86_64.so" "$p/lib/libSDL3.so.0" "$LD_LIBRARY_PATH/libvulkan.so.1" "$s/libatomic.so.1" "$s/libgcc_s.so.1" "$s/libc.so.6" "$s/crtn.o" -Map="$r/evidence/baseline$kind.map" -o "$d/tower_vulkan_window"
 ln -sf "$rt/libclang_rt.$kind-x86_64.so" "$d/lib/"
done
