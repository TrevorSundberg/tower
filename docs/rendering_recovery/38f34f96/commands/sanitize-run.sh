#!/bin/bash
set -euo pipefail
source "${VSYNC_ENV:-.vsync/e/commands/env}"
san=$1; tag=$2; leaks=$3
cd "$R/e/san"; ulimit -c 0
lib=/usr/lib/llvm-19/lib/clang/19/lib/linux
env LD_LIBRARY_PATH="$lib:$P/lib:$L" ASAN_OPTIONS="detect_leaks=$leaks:external_symbolizer_path=/usr/bin/llvm-symbolizer-19" TSAN_OPTIONS="halt_on_error=1" "$R/build/san/window.$san" --frames 100 >"$tag.log" 2>&1 &
pid=$!; trap 'if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi; wait "$pid" || :' EXIT
for n in {1..180}; do
 if ! kill -0 "$pid" 2>/dev/null; then rc=0; wait "$pid" || rc=$?; trap - EXIT; echo "$rc" >"$tag.exit"; exit 48; fi
 if rg -qx 'first frame presented' "$tag.log"; then break; fi; sleep .02
done
rg -qx 'first frame presented' "$tag.log"
id=$(xdotool search --pid "$pid" --name '^Tower Vulkan Window$')
rg 'libSDL3|libvulkan|libclang_rt|libGLX_nvidia|libnvidia-glcore' "/proc/$pid/maps" >"$tag.maps"
xdotool windowactivate --sync "$id"
for i in {1..4}; do xdotool key v; sleep .10; done
rc=0; wait "$pid" || rc=$?; trap - EXIT; echo "$rc" >"$tag.exit"
test "$rc" = 0
rg -qx 'presented_frames=100' "$tag.log"
test "$(sed -n 's/^present_mode=//p' "$tag.log" | paste -sd' ')" = '2 0 2 0 2'
