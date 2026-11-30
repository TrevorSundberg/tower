#!/bin/bash
set -euo pipefail
source "${VSYNC_ENV:-.vsync/e/commands/env}"
source "$R/e/commands/wayland-env"
export WAYLAND_DISPLAY=wayland-1 SWAYSOCK="$XDG_RUNTIME_DIR/sway-ipc.$(id -u).$(cat "$R/run/sway.pid").sock" LD_LIBRARY_PATH="$P/lib:$L"
dir="$R/e/early-key-control"; mkdir -p "$dir"; cd "$dir"
for name in baseline candidate; do
 exe="$R/orig/window"; if [[ $name == candidate ]]; then exe="$P/tower_vulkan_window"; fi
 gdb -q -nx -batch -ex 'set disable-randomization off' -ex run -ex 'bt 18' -ex 'info sharedlibrary' --args "$exe" --frames 100 >"$name.log" 2>&1 &
 pid=$!
 for n in {1..220}; do if rg -qx 'first frame presented' "$name.log"; then break; fi; kill -0 "$pid"; sleep .03; done
 rg -qx 'first frame presented' "$name.log"
 WAYLAND_DEBUG=client wtype -P v -s 450 -p v 2>"$name.keyboard"
 rc=0; wait "$pid" || rc=$?; echo "$rc" >"$name.gdb-exit"
done
