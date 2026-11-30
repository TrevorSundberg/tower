#!/bin/bash
# Arguments: fresh evidence directory, verified extracted sample directory, private desktop prefix
set -euo pipefail
cmds=$(cd -- "$(dirname -- "$0")" && pwd)
app=$(realpath "$2")
sys=$(realpath "$3")
mkdir "$1"
out=$(realpath "$1")
cd "$out"
export PATH="$sys/usr/bin:$PATH" LD_LIBRARY_PATH="$sys/usr/lib/x86_64-linux-gnu"
export XDG_RUNTIME_DIR=$(mktemp -d) XDG_DATA_DIRS="$sys/usr/share:/usr/share" XDG_SESSION_TYPE=wayland
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=2 WLR_LIBINPUT_NO_DEVICES=1
unset WAYLAND_DISPLAY DISPLAY SWAYSOCK SDL_VIDEO_DRIVER SDL_VIDEODRIVER
jq --arg lib "$sys/usr/lib/x86_64-linux-gnu/libvulkan_lvp.so" '.ICD.library_path=$lib' "$sys/usr/share/vulkan/icd.d/lvp_icd.x86_64.json" >lvp.json
export VK_ICD_FILENAMES="$out/lvp.json" VK_LAYER_PATH="$sys/usr/share/vulkan/explicit_layer.d"
sway --unsupported-gpu -d -c "$cmds/sway.conf" >sway.log 2>&1 &
spid=$!
pid=''
cleanup(){
 if [[ -n $pid ]]; then kill "$pid" 2>/dev/null || :; wait "$pid" || :; fi
 kill "$spid" 2>/dev/null || :; wait "$spid" || :
 rm -r -- "$XDG_RUNTIME_DIR"
}
trap cleanup EXIT
for ((i=0;i<100;i++)); do
 sockets=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock)
 displays=("$XDG_RUNTIME_DIR"/wayland-*)
 if [[ -S ${sockets[0]} && -S ${displays[0]} ]]; then break; fi
 kill -0 "$spid"; sleep .05
done
export SWAYSOCK=${sockets[0]} WAYLAND_DISPLAY=$(basename "${displays[0]}")
ctl(){ swaymsg -r "$*" | tee -a controls.jsonl | jq -e 'length>0 and all(.[];.success)'; }
ctl 'workspace 1'
swaymsg -r -t get_outputs >baseline.outputs
jq -e 'sort_by(.name)|map([.name,.active,.scale,.rect.x,.rect.y,.rect.width,.rect.height,.current_mode.width,.current_mode.height])==[["HEADLESS-1",true,1,0,0,1600,1000,1600,1000],["HEADLESS-2",true,2,1600,128,1280,720,2560,1440]]' baseline.outputs
grim -s 1 -o HEADLESS-1 baseline.1.png
grim -s 2 -o HEADLESS-2 baseline.2.png
export VK_LAYER_SETTINGS_PATH="$cmds" VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct:VK_LAYER_KHRONOS_validation
export VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT
export GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_CAPTURE_FILE="$out/window.gfxr"
if [[ ${SDL_TRACE:-0} == 1 ]]; then
 WAYLAND_DEBUG=client stdbuf -oL ltrace -o sdl.calls -F "$cmds/sdl.conf" -e 'SDL_GetWindowSize*' /bin/sh "$app/open_fragment" >game.log 2>wayland.log &
 launcher=$!
 for ((i=0;i<100;i++)); do
   pid=$(pgrep -P "$launcher" | head -1) && [[ -n $pid ]] && break
   kill -0 "$launcher"; sleep .02
 done
else
 WAYLAND_DEBUG=client stdbuf -oL "$app/open_fragment" >game.log 2>wayland.log &
 pid=$!; launcher=$pid
fi
for ((i=0;i<200;i++)); do if rg -qx 'first frame presented' game.log; then break; fi; kill -0 "$pid"; sleep .05; done
rg -qx 'first frame presented' game.log
rg 'libSDL3|libvulkan|VkLayer' "/proc/$pid/maps" >libs.maps
key(){ WAYLAND_DEBUG=client wtype -s 80 -M alt -s 50 -P Return -s 60 -p Return -s 50 -m alt 2>>keyboard.log; }
window(){ ctl "[pid=$pid] $*"; }
snap(){
 local tag=$1
 sleep .30
 swaymsg -r -t get_outputs >"$tag.outputs"
 swaymsg -r -t get_tree >"$tag.tree"
 jq -ce --argjson pid "$pid" '.nodes[]|select(.type=="output")|.name as $o|..|objects|select(.pid?==$pid and .shell=="xdg_shell")|{output:$o,id,pid,focused,fullscreen_mode,border,rect,window_rect,deco_rect}' "$tag.tree" >"$tag.geometry"
 grim -s 1 -o HEADLESS-1 "$tag.1.png"
 grim -s 2 -o HEADLESS-2 "$tag.2.png"
 if [[ -f sdl.calls ]]; then wc -l <sdl.calls >"$tag.sdl-lines"; fi
 wc -l <wayland.log >"$tag.wl-lines"
 wc -l <game.log >"$tag.game-lines"
}
snap 01-initial
read -r ow oh < <(jq -r '[511+.rect.width-.window_rect.width,293+.rect.height-.window_rect.height+.deco_rect.height]|@tsv' 01-initial.geometry)
window resize set width "$ow" px height "$oh" px
window move position 103 px 87 px
snap 02-A-resized
key; snap 03-A-full
key; snap 04-A-restored
window move container to output HEADLESS-2
window focus
snap 05-B-moved
key; snap 06-B-full
key; snap 07-B-restored
window move container to output HEADLESS-1
window focus
snap 08-A-returned
key; snap 09-A-full-again
key; snap 10-A-restored-again
window kill
for ((i=0;i<150;i++)); do if ! kill -0 "$pid" 2>/dev/null; then break; fi; sleep .04; done
if kill -0 "$pid" 2>/dev/null; then echo 'App did not close' >&2; exit 1; fi
rc=0; wait "$launcher" || rc=$?; echo "$rc" >exit; pid=''; test "$rc" = 0
swaymsg -r -t get_tree >after.tree
swaymsg exit >sway-exit.txt || { test ! -S "$SWAYSOCK" || exit 1; }
wait "$spid"
trap - EXIT
rm -r -- "$XDG_RUNTIME_DIR"
