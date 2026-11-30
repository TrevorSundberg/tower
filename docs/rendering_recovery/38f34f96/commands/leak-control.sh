#!/bin/bash
set -euo pipefail
source "${VSYNC_ENV:-.vsync/e/commands/env}"
B="$R/build/san"; cd "$B"
base="$R/build/original-source"
mkdir -p "$base"
tar xf "$(jq -r '.inputs[0].members["tower-window-linux-x64.tar.gz"].file' "$R/e/input-manifest.json")" -C "$base" 'Tower shaders/window_source'
s="$base/Tower shaders/window_source"
"$P/towerc" "$s/examples/tower_vulkan_window.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower" --emit llvm-optimized -o old.ll
opt -passes=forceattrs,asan -force-attribute=sanitize_address -asan-globals-live-support=0 -S old.ll -o old.asan.ll
llc -relocation-model=pic -function-sections -data-sections -filetype=obj old.asan.ll -o old.asan.o
sys=/usr/lib/x86_64-linux-gnu; lib=/usr/lib/llvm-19/lib/clang/19/lib/linux
x86_64-linux-gnu-ld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 --gc-sections "$sys/Scrt1.o" "$sys/crti.o" old.asan.o runtime.asan.o "$lib/libclang_rt.asan-x86_64.so" "$P/lib/libSDL3.so.0" "$L/libvulkan.so.1" "$sys/libatomic.so.1" "$sys/libgcc_s.so.1" "$sys/libc.so.6" "$sys/crtn.o" -Map="$R/e/san/old.asan.map" -o old.asan
cd "$R/e/san"
for tag in baseline-resizes baseline-static candidate-resident; do
 exe="$B/old.asan"; pre="$lib/libclang_rt.asan-x86_64.so"
 if [[ $tag == candidate-resident ]]; then exe="$B/window.asan"; pre="$pre:libGLX_nvidia.so.0"; fi
 env LD_PRELOAD="$pre" LD_LIBRARY_PATH="$lib:$P/lib:$L" ASAN_OPTIONS=detect_leaks=1 "$exe" --frames 120 >"$tag.log" 2>&1 &
 pid=$!
 trap 'if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi; wait "$pid" || :' EXIT
 for n in {1..200}; do if rg -qx 'first frame presented' "$tag.log"; then break; fi; kill -0 "$pid"; sleep .02; done
 rg -qx 'first frame presented' "$tag.log"; id=$(xdotool search --pid "$pid" --name '^Tower Vulkan Window$')
 cat "/proc/$pid/maps" >"$tag.maps"; xdotool windowactivate --sync "$id"
 for w in 715 720 715 720; do
  if [[ $tag == baseline-resizes ]]; then xdotool windowsize --sync "$id" "$w" 450
  elif [[ $tag == candidate-resident ]]; then xdotool key v; fi
  sleep .14
 done
 rc=0; wait "$pid" || rc=$?; trap - EXIT; echo "$rc" >"$tag.exit"
done
