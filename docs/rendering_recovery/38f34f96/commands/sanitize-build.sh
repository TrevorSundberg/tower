#!/bin/bash
set -euo pipefail
source "${VSYNC_ENV:-.vsync/e/commands/env}"
B="$R/build/san"; mkdir -p "$B" "$R/e/san"; cd "$B"
"$P/towerc" "$P/window_source/examples/tower_vulkan_window.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$P/window_source/bedrock.tower" --foundation "$P/window_source/foundation.tower" --emit llvm-optimized --depfile "$R/e/window.d" -o window.ll
for san in asan tsan; do
 pass=(-passes=forceattrs,asan -force-attribute=sanitize_address -asan-globals-live-support=0)
 if [[ $san == tsan ]]; then pass=('-passes=forceattrs,tsan-module,function(tsan)' -force-attribute=sanitize_thread -tsan-handle-cxx-exceptions=false); fi
 for mod in window runtime; do
  input=window.ll; if [[ $mod == runtime ]]; then input="$R/build/fixture/runtime.bc"; fi
  opt "${pass[@]}" -S "$input" -o "$mod.$san.ll"
  llc -relocation-model=pic -function-sections -data-sections -filetype=obj "$mod.$san.ll" -o "$mod.$san.o"
 done
 awk -v san="$san" '/^define /{on=($0~/@main\(|present_frame_selection_with|present_query_mode/)} on && (/^define/ || $0~("__" san "_")){print}' "window.$san.ll" >"$R/e/san/$san.instrumentation"
 rg -q "__${san}_" "$R/e/san/$san.instrumentation"
 sys=/usr/lib/x86_64-linux-gnu
 rt=/usr/lib/llvm-19/lib/clang/19/lib/linux
 x86_64-linux-gnu-ld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 --gc-sections "$sys/Scrt1.o" "$sys/crti.o" "window.$san.o" "runtime.$san.o" "$rt/libclang_rt.$san-x86_64.so" "$P/lib/libSDL3.so.0" "$L/libvulkan.so.1" "$sys/libatomic.so.1" "$sys/libgcc_s.so.1" "$sys/libc.so.6" "$sys/crtn.o" -Map="$R/e/san/$san.map" -o "window.$san"
done
