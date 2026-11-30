#!/bin/bash
set -euo pipefail
source "${VSYNC_ENV:-.vsync/e/commands/env}"
source "$R/e/commands/wayland-env"
export WAYLAND_DISPLAY=wayland-1 SWAYSOCK="$XDG_RUNTIME_DIR/sway-ipc.$(id -u).$(cat "$R/run/sway.pid").sock"
cd "$R/e/san"; ulimit -c 0
for i in {1..30}; do
 tag="wayland-thread-$i"
 env LD_LIBRARY_PATH="/usr/lib/llvm-19/lib/clang/19/lib/linux:$P/lib:$L" TSAN_OPTIONS=halt_on_error=1 "$R/build/san/window.tsan" --present-mode 1 --frames 100 >"$tag.log" 2>&1 &
 pid=$!
 for n in {1..250}; do if rg -qx 'first frame presented' "$tag.log" || ! kill -0 "$pid" 2>/dev/null; then break; fi; sleep .02; done
 if ! kill -0 "$pid" 2>/dev/null; then
  rc=0; wait "$pid" || rc=$?; echo "$rc" >"$tag.exit"; rg -q 'personality|unexpected memory mapping|layout is incompatible' "$tag.log"; continue
 fi
 trap 'if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi; wait "$pid" || :' EXIT
 rg -qx 'first frame presented' "$tag.log"; rg 'libSDL3|libvulkan|libclang_rt' "/proc/$pid/maps" >"$tag.maps"
 wtype -s 150 -k v -s 130 -k v -s 80
 rc=0; wait "$pid" || rc=$?; echo "$rc" >"$tag.exit"; trap - EXIT
 test "$rc" = 0; rg -qx 'retained_present_mode=2' "$tag.log"; rg -qx 'presented_frames=100' "$tag.log"; exit 0
done
exit 1
