#!/bin/bash
set -eu
W=$1
O=$W/out
L=$W/sysroot/usr/lib/x86_64-linux-gnu
export XDG_RUNTIME_DIR=$W/run WAYLAND_DISPLAY=tower-hw
unset DISPLAY XAUTHORITY
export XDG_DATA_DIRS=$W/sysroot/usr/share:/usr/local/share:/usr/share
export LD_LIBRARY_PATH=$W/linux/lib:$L:$L/weston
export VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json
bash "$O/test-headless.sh" "$W" > "$O/probe-compositor.log" 2>&1 & p=$!
drain() {
  if kill -0 "$p" 2>/dev/null; then kill -TERM "$p"; fi
  local s=0; wait "$p" || s=$?; echo "$s" > "$O/probe-compositor.exit"
}
trap drain EXIT
for i in {1..100}; do if [[ -S "$W/run/tower-hw" ]]; then break; fi; sleep .02; done
"$W/sysroot/usr/bin/wayland-info" > "$O/probe-registry.log"
export SDL_VIDEO_DRIVER=wayland WAYLAND_DEBUG=client
export VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct VK_LAYER_PATH=$W/sysroot/usr/share/vulkan/explicit_layer.d
export GFXRECON_CAPTURE_FILE=$O/probe.gfxr GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_MEMORY_TRACKING_MODE=unassisted
cd "$W/client"
s=0
timeout -k 1 5 ./tower_vulkan_window --frames 1 --adapter 0 > "$O/probe.log" 2> "$O/probe.wl" || s=$?
echo "$s" > "$O/probe.exit"
if [[ -s "$O/probe.gfxr" ]]; then "$W/sysroot/usr/bin/gfxrecon-convert" "$O/probe.gfxr" --output "$O/probe.jsonl"; fi
exit "$s"
