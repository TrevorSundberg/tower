#!/bin/bash
set -eu -o pipefail
source .lsan/out/env.sh
"$tc" "$o/window_only.tower" --foundation "$w/release/scaffolding/foundation.tower" --library --emit llvm-optimized -o "$w/window_only.ll"
"$w/instrument" address "$w/window_only.ll" "$w/window_only.address.ll"
llc -filetype=obj -function-sections -relocation-model=pic "$w/window_only.address.ll" -o "$w/window_only.o"
clang -fsanitize=address -Wl,--gc-sections "$w/window_only.o" "$root/input/window/runtime.o" "$sdl/libSDL3.so.0" "$lib/libvulkan.so.1" -o "$w/window_only"
for mode in video window; do
 for rep in 1 2; do
  args=(); if [[ $mode == window ]]; then args+=(window); fi
  rc=0
  "$w/window_only" "${args[@]}" > "$o/setup-$mode-$rep.log" 2>&1 || rc=$?
  echo "$mode $rep $rc" >> "$o/setup-exits"
 done
done
