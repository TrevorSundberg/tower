#!/bin/bash
set -euo pipefail
w=$(realpath "$1"); e=$(cd "$(dirname "$0")/.." && pwd); sdk=${SDK:-/tmp/finish-cce07bd9/sdk}
export LD_LIBRARY_PATH="$sdk/usr/lib/x86_64-linux-gnu:$w/sys/usr/lib/x86_64-linux-gnu" PATH="$sdk/usr/bin:$w/sys/usr/bin:$PATH"
s="$w/fixed/Tower shaders/window_source"; out=$(mktemp -d); trap 'rm -r "$out"' EXIT; cd "$out"
for test in window_removed_display rgba8; do
 entry="$w/prev/tests/$test.tower"; if [[ $test == window_removed_display ]]; then entry="$w/src/scaffolding/tests/$test.tower"; fi
 "$w/fixed/Tower shaders/towerc" "$entry" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower" --emit llvm-optimized -o test.ll
 llc-19 -relocation-model=pic -function-sections -data-sections -filetype=obj test.ll -o test.o
 flags=()
 if [[ $test == window_removed_display ]]; then
  for fn in SDL_GetDisplayForWindow SDL_GetWindowFlags SDL_GetWindowFullscreenMode SDL_GetCurrentDisplayMode SDL_GetDesktopDisplayMode SDL_GetWindowPosition SDL_GetWindowSize SDL_GetWindowSizeInPixels SDL_GetError; do flags+=(--wrap="$fn"); done
 fi
 x86_64-linux-gnu-ld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 --gc-sections "${flags[@]}" "$sdk/usr/lib/x86_64-linux-gnu/Scrt1.o" test.o "$w/fixed-build/runtime.o" /lib/x86_64-linux-gnu/libc.so.6 -o "$test"
 "./$test"
done
