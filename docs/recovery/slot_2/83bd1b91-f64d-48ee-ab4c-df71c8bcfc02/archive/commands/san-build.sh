#!/bin/bash
set -euo pipefail
source "${BORDER_ENV:-.task/evidence/commands/env}"
B="$R/sanitized"
mkdir -p "$B" "$E/san"; cd "$B"
"$P/towerc" "$P/window_source/examples/tower_vulkan_window.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$P/window_source/bedrock.tower" --foundation "$P/window_source/foundation.tower" --emit llvm-optimized --depfile window.d -o window.ll
"$A/towerc" "$A/window_source/examples/tower_vulkan_window.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$A/window_source/bedrock.tower" --foundation "$A/window_source/foundation.tower" --emit llvm-optimized -o baseline.ll
opt -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_reallocate,tower_trap,tower_print,tower_strict_float_binary,tower_strict_float_from_integer "$P/window_source/runtime-host-linux-x64.ll" -o runtime.bc
for san in asan tsan; do
 pass=(-passes=forceattrs,asan -force-attribute=sanitize_address -asan-globals-live-support=0)
 [[ $san != tsan ]] || pass=('-passes=forceattrs,tsan-module,function(tsan)' -force-attribute=sanitize_thread -tsan-handle-cxx-exceptions=false)
 mods=(window runtime baseline)
 for mod in "${mods[@]}"; do
  input="$mod.ll"; [[ $mod != runtime ]] || input=runtime.bc
  opt "${pass[@]}" -S "$input" -o "$mod.$san.ll"
  llc -relocation-model=pic -function-sections -data-sections -filetype=obj "$mod.$san.ll" -o "$mod.$san.o"
 done
 awk -v san="$san" '/^define /{on=($0~/tower.fn.run_window_frames/)} on && (/^define/ || $0~("__" san "_") || /SDL_PumpEvents|SDL_SetWindowPosition|window_toggle_border|window_observed_mode/){print}' "window.$san.ll" >"$E/san/$san.instrumentation"
 rg -q "__${san}_" "$E/san/$san.instrumentation"
 sys=/usr/lib/x86_64-linux-gnu; rt=/usr/lib/llvm-19/lib/clang/19/lib/linux
 for mod in "${mods[@]}"; do
  [[ $mod != runtime ]] || continue
  d="$B/$mod.$san"; mkdir -p "$d"
  cp -a "$P"/{open,open_fragment,lib,triangle.spv,color.spv} "$d/"
  x86_64-linux-gnu-ld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 --gc-sections "$sys/Scrt1.o" "$sys/crti.o" "$mod.$san.o" "runtime.$san.o" "$rt/libclang_rt.$san-x86_64.so" "$P/lib/libSDL3.so.0" "$L/libvulkan.so.1" "$sys/libatomic.so.1" "$sys/libgcc_s.so.1" "$sys/libc.so.6" "$sys/crtn.o" -Map="$E/san/$mod.$san.map" -o "$d/tower_vulkan_window"
 done
done
cp window.d "$E/san/"
