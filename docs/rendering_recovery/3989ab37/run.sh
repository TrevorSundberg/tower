#!/bin/bash
set -euo pipefail
t=$(pwd -P)
o="$t/evidence/${1:?fresh run name}"
mkdir "$o"
cd "$t/external"
exec >"$o/commands.log" 2>&1
set -x
app="$t/Desktop with spaces/tower-vertex-color"
m=$t/modern
b=$t/book
ml=$m/usr/lib/x86_64-linux-gnu
export LD_LIBRARY_PATH=$b/usr/lib/x86_64-linux-gnu PATH="$b/usr/bin:/usr/local/bin:/usr/bin:/bin"
export XDG_RUNTIME_DIR=$(mktemp -d /tmp/s3989.XXXXXX)
export XDG_SESSION_TYPE=wayland XDG_DATA_DIRS="$m/usr/share:$b/usr/share:/usr/share"
unset DISPLAY WAYLAND_DISPLAY SWAYSOCK
export SDL_VIDEO_DRIVER=wayland VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json
env WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=2 WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=gles2 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD129 "$ml/ld-linux-x86-64.so.2" --library-path "$ml:$LD_LIBRARY_PATH" "$m/usr/bin/sway" --unsupported-gpu -d -c "$t/evidence/sway.conf" >"$o/sway.log" 2>&1 &
sp=$!
finish(){
 r=$?; set +ex
 if [[ -n ${pid:-} ]]; then kill -TERM "$pid" 2>/dev/null; wait "$pid"; echo "$?" >"$o/app.exit"; fi
 kill -TERM "$sp" 2>/dev/null; wait "$sp"; sr=$?; echo "$sr" >"$o/sway.exit"
 if ! rmdir "$XDG_RUNTIME_DIR"; then echo 'runtime not empty'; ls -l "$XDG_RUNTIME_DIR"; r=1; fi
 if [[ "$r" == 0 ]]; then r=$sr; fi
 exit "$r"
}
trap finish EXIT
for i in {1..100}; do
 if rg -q 'Running compositor on wayland display' "$o/sway.log"; then break; fi
 kill -0 "$sp"; sleep .05
done
for marker in 'Creating GLES2 renderer' 'EGL vendor: NVIDIA' 'Created GBM allocator with backend nvidia' 'Using DRM node /dev/dri/renderD129'; do rg -F "$marker" "$o/sway.log"; done
ss=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock); export SWAYSOCK=${ss[0]}
for s in "$XDG_RUNTIME_DIR"/wayland-*; do if [[ -S "$s" ]]; then export WAYLAND_DISPLAY=${s##*/}; break; fi; done
: "${WAYLAND_DISPLAY:?missing socket}"
ipc(){ swaymsg -r "$@" | jq -e 'length>0 and all(.[];.success)'; }
ipc 'workspace 1'
ipc 'seat seat0 cursor set 1450 900'
swaymsg -rt get_outputs >"$o/outputs-start.json"
export VK_LAYER_PATH="$b/usr/share/vulkan/explicit_layer.d" VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct:VK_LAYER_KHRONOS_validation
export VK_LOADER_DEBUG=layer VK_LAYER_SETTINGS_PATH="$t/evidence" GFXRECON_CAPTURE_FILE="$o/window.gfxr" GFXRECON_CAPTURE_FILE_TIMESTAMP=false
pwd >"$o/launcher-cwd"
env LD_PRELOAD="$t/observer.so" SDL_EVENT_LOGGING=1 WAYLAND_DEBUG=client stdbuf -oL "$app/open" >"$o/window.log" 2>"$o/client.log" &
pid=$!
for i in {1..160}; do if rg -qx 'presented_swapped_colors=0' "$o/window.log"; then break; fi; kill -0 "$pid"; sleep .05; done
rg -qx 'presented_swapped_colors=0' "$o/window.log"
rg -F "$app/lib/libSDL3.so.0" "/proc/$pid/maps" >"$o/sdl-maps"
id=$(swaymsg -rt get_tree | jq -er --argjson pid "$pid" '..|objects|select(.pid?==$pid and .shell=="xdg_shell")|.id')
select_color(){
 local before want=$1
 before=$(wc -l <"$o/window.log")
 wtype -s 50 -k c
 for i in {1..100}; do
  if tail -n +"$((before+1))" "$o/window.log" | rg -x "presented_swapped_colors=$want"; then return; fi
  kill -0 "$pid"; sleep .04
 done
 echo "Timeout awaiting color $want"; return 1
}
capture(){
 local key=$1
 sleep .22
 swaymsg -rt get_outputs >"$o/$key.outputs"
 swaymsg -rt get_tree >"$o/tree.tmp"
 jq -e --argjson id "$id" --argjson pid "$pid" --arg output "$output" '
   .nodes[]|select(.name==$output)|..|objects|select(.id?==$id and .pid==$pid and .visible and .focused and .shell=="xdg_shell")
   |{id,pid,shell,name,app_id,rect,window_rect,visible,focused}' "$o/tree.tmp" >"$o/$key.geometry"
 jq -e --argjson w "$width" --argjson h "$height" '.window_rect.width==$w and .window_rect.height==$h' "$o/$key.geometry"
 rg '^SDL_OBS' "$o/window.log" | tail -1 >"$o/$key.sdl"
 awk '/^swapchain_display=/{d=$0} /^swapchain_width=/{w=$0} /^swapchain_height=/{h=$0} END{print d,w,h}' "$o/window.log" >"$o/$key.chain"
 grim -o "$output" -s "$scale" "$o/$key.png"
 wc -l "$o/window.log" "$o/client.log" >>"$o/$key.boundary"
}
for stage in initial moved resized returned; do
 case "$stage" in
 initial) width=64; height=32; output=HEADLESS-1; scale=1;;
 moved) output=HEADLESS-2; scale=1.5; ipc "[con_id=$id] move container to workspace 2"; ipc 'workspace 2'; ipc "[con_id=$id] move absolute position 1760 px 288 px";;
 resized) width=192; height=96; ipc "[con_id=$id] resize set width $width px height $height px";;
 returned) output=HEADLESS-1; scale=1; ipc "[con_id=$id] move container to workspace 1"; ipc 'workspace 1';;
 esac
 if [[ "$stage" != initial ]]; then select_color 0; fi
 capture "$stage-original"
 if [[ "$scale" == 1.5 ]]; then ipc 'output HEADLESS-2 scale_filter nearest'; capture "$stage-original-nearest"; ipc 'output HEADLESS-2 scale_filter smart'; fi
 select_color 1; capture "$stage-swapped"
 if [[ "$scale" == 1.5 ]]; then ipc 'output HEADLESS-2 scale_filter nearest'; capture "$stage-swapped-nearest"; ipc 'output HEADLESS-2 scale_filter smart'; fi
done
ipc "[con_id=$id] kill"
for i in {1..100}; do if ! kill -0 "$pid" 2>/dev/null; then break; fi; sleep .05; done
if kill -0 "$pid" 2>/dev/null; then echo 'close timed out'; exit 1; fi
wait "$pid" && ar=0 || ar=$?; echo "$ar" >"$o/app.exit"; unset pid; test "$ar" = 0
rm "$o/tree.tmp"
