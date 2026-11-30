#!/bin/bash
set -euo pipefail
t=$(realpath "$1")
o=$t/evidence/$2
mkdir "$o"
cd "$t/external"
exec >"$o/observer.log" 2>&1
set -x
date -u
app="$t/Desktop with spaces/tower-vertex-color"
b=$t/book
m=$t/modern
ml=$m/usr/lib/x86_64-linux-gnu
export LD_LIBRARY_PATH="$b/usr/lib/x86_64-linux-gnu"
export PATH="$b/usr/bin:/usr/local/bin:/usr/bin:/bin"
export XDG_RUNTIME_DIR="$t/runtime" XDG_SESSION_TYPE=wayland
export XDG_DATA_DIRS="$m/usr/share:$b/usr/share:/usr/share"
unset DISPLAY WAYLAND_DISPLAY SWAYSOCK
export SDL_VIDEO_DRIVER=wayland VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json
env WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=gles2 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD129 "$ml/ld-linux-x86-64.so.2" --library-path "$ml:$LD_LIBRARY_PATH" "$m/usr/bin/sway" --unsupported-gpu -d -c "$t/evidence/sway.conf" >"$o/sway.log" 2>&1 &
sp=$!
finish(){
  r=$?; set +ex
  if [[ -n ${pid:-} ]]; then
    if kill -0 "$pid" 2>/dev/null; then kill -TERM "$pid"; fi
    wait "$pid"; echo "$?" > "$o/app.exit"
  fi
  kill -TERM "$sp" 2>/dev/null
  wait "$sp"; echo "$?" >"$o/sway.exit"
  exit "$r"
}
trap finish EXIT
for i in {1..100}; do
 if rg -q 'Running compositor on wayland display' "$o/sway.log"; then break; fi
 kill -0 "$sp"; sleep .05
done
for marker in 'Creating GLES2 renderer' 'EGL vendor: NVIDIA' 'Created GBM allocator with backend nvidia' 'Using DRM node /dev/dri/renderD129'; do rg -F "$marker" "$o/sway.log"; done
ss=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock); export SWAYSOCK=${ss[0]}
for s in "$XDG_RUNTIME_DIR"/wayland-*; do if [[ -S $s ]]; then export WAYLAND_DISPLAY=${s##*/}; break; fi; done
: "${WAYLAND_DISPLAY:?missing socket}"
swaymsg -rt get_outputs >"$o/outputs.json"
swaymsg -r 'seat seat0 cursor set 540 365'
if [[ ${3:-traced} == traced ]]; then
export VK_LAYER_PATH="$b/usr/share/vulkan/explicit_layer.d" VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct:VK_LAYER_KHRONOS_validation
export VK_LOADER_DEBUG=layer VK_LAYER_SETTINGS_PATH="$t/evidence" GFXRECON_CAPTURE_FILE="$o/window.gfxr" GFXRECON_CAPTURE_FILE_TIMESTAMP=false
else
 unset VK_LAYER_PATH VK_INSTANCE_LAYERS VK_LOADER_DEBUG VK_LAYER_SETTINGS_PATH GFXRECON_CAPTURE_FILE GFXRECON_CAPTURE_FILE_TIMESTAMP
fi
pwd >"$o/launcher-cwd"
stdbuf -oL "$app/open" >"$o/window.log" 2>"$o/loader.log" &
pid=$!
await_line(){
 for i in {1..120}; do
   if rg -qx "$1" "$o/window.log"; then return 0; fi
   kill -0 "$pid" || { cat "$o/window.log"; return 1; }; sleep .05
 done
 echo "timed out waiting for $1"; return 1
}
await_line presented_swapped_colors=0
rg -qx wayland "$o/window.log"
rg 'libSDL3|libvulkan|VkLayer|libnvidia' "/proc/$pid/maps" >"$o/maps"
rg -F "$app/lib/libSDL3.so.0" "$o/maps"
id=$(swaymsg -rt get_tree | jq -er --argjson pid "$pid" '..|objects|select(.pid?==$pid and .shell=="xdg_shell")|.id')
result=0
for state in original swapped resized; do
 w=64; h=32
 case $state in
 swapped) wtype -s 50 -k c; await_line presented_swapped_colors=1;;
 resized) w=192; h=96; swaymsg -r "[con_id=$id] resize set width $w px height $h px" | jq -e 'all(.[];.success)'; await_line swapchain_width=192;;
 esac
 sleep .35
 swaymsg -rt get_tree | jq -e --argjson id "$id" '..|objects|select(.id?==$id)|{id,pid,name,app_id,rect,window_rect,shell,visible,focused}' >"$o/$state.geometry"
 jq -e --argjson w "$w" --argjson h "$h" '.focused and .visible and .window_rect.width==$w and .window_rect.height==$h' "$o/$state.geometry"
 jq -e '[.[]|select(.active)]|length==1 and .[0].rect.x==0 and .[0].rect.y==0 and .[0].scale==1 and .[0].transform=="normal"' "$o/outputs.json"
 read -r x y < <(jq -r '[.rect.x+.window_rect.x,.rect.y+.window_rect.y]|@tsv' "$o/$state.geometry")
 grim -o HEADLESS-1 "$o/$state.png"
 pngtopnm "$o/$state.png" | pamcut -left "$x" -top "$y" -width "$w" -height "$h" | pamdepth 255 | pamtopnm >"$o/$state.ppm"
 cmp "$o/$state.ppm" "$t/s12/oracle/$state.ppm" || result=1
 echo "$state $x $y $w $h" >>"$o/crops.txt"
done
swaymsg -r "[con_id=$id] kill" | jq -e 'all(.[];.success)'
for i in {1..100}; do if ! kill -0 "$pid" 2>/dev/null; then break; fi; sleep .05; done
if kill -0 "$pid" 2>/dev/null; then echo 'close timeout'; exit 1; fi
wait "$pid" && r=0 || r=$?
echo "$r" >"$o/app.exit"; unset pid; test "$r" = 0
exit "$result"
