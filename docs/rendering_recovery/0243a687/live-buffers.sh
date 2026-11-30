#!/bin/bash
set -euo pipefail
r=$(realpath "$1")
tag=$2
shift 2
dir="$r/evidence/$tag"; mkdir "$dir"; cd "$dir"
cmds="$r/evidence"; app="${WINDOW_APP:-$r/game/Tower shaders}"; sys="$r/sys"; lib="$sys/usr/lib/x86_64-linux-gnu"
export LD_LIBRARY_PATH="$lib" PATH="$sys/usr/bin:$PATH" XDG_DATA_DIRS="$sys/usr/share:/usr/share" XDG_SESSION_TYPE=wayland
mkdir -m 700 run
export XDG_RUNTIME_DIR=/proc/$$/cwd/run
unset DISPLAY WAYLAND_DISPLAY SWAYSOCK SDL_VIDEO_DRIVER SDL_VIDEODRIVER
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=2 WLR_LIBINPUT_NO_DEVICES=1
ml="$r/modern/sys/usr/lib/x86_64-linux-gnu"
jq --arg lib "$lib/libvulkan_lvp.so" '.ICD.library_path=$lib' "$sys/usr/share/vulkan/icd.d/lvp_icd.x86_64.json" >lvp.json
export VK_ICD_FILENAMES="$dir/lvp.json" VK_LAYER_PATH="$sys/usr/share/vulkan/explicit_layer.d"
"$ml/ld-linux-x86-64.so.2" --library-path "$ml:$lib" "$r/modern/sys/usr/bin/sway" --unsupported-gpu -d -c "${SWAY_CONFIG:-$cmds/sway.conf}" >sway.log 2>&1 &
spid=$!
cleanup(){
 rc=$?; trap - EXIT
 if [[ -n ${pid:-} ]] && kill -0 "$pid" 2>/dev/null; then kill -KILL "$pid" 2>/dev/null || :; fi
 if [[ -n ${kbd:-} ]]; then wait "$kbd" || :; fi
 if [[ -n ${launcher:-} ]]; then wait "$launcher" || :; fi
 kill -CONT "$spid" 2>/dev/null || :
 kill "$spid" 2>/dev/null || :; wait "$spid" || :
 echo "$rc" >harness.exit; exit "$rc"
}
trap cleanup EXIT
for i in {1..100}; do sockets=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock); displays=("$XDG_RUNTIME_DIR"/wayland-*); [[ -S ${sockets[0]} && -S ${displays[0]} ]] && break; kill -0 "$spid"; sleep .05; done
export SWAYSOCK=${sockets[0]} WAYLAND_DISPLAY=$(basename "${displays[0]}")
ctl(){ echo "$*" >>actions; swaymsg -r "$*" | tee -a controls | jq -e 'length>0 and all(.[];.success)' >/dev/null; }
ctl 'workspace 1'
wayland-info >globals 2>globals.err
swaymsg -r -t get_outputs >outputs.json
grim -s 1 -o HEADLESS-1 blank.png
export VK_LAYER_SETTINGS_PATH="$r/route/commands" VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct:VK_LAYER_KHRONOS_validation
export GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_CAPTURE_FILE="$dir/window.gfxr" GFXRECON_CAPTURE_FILE_FLUSH=true
entry=$1; shift
WAYLAND_DEBUG=client SDL_EVENT_LOGGING=2 stdbuf -oL ltrace -o sdl.calls -F "$cmds/sdl.conf" -e 'SDL_GetWindowFlags+SDL_GetWindowSize*+SDL_GetCurrentVideoDriver+SDL_SetWindowBordered+SDL_DestroyWindow' /bin/sh "$app/$entry" "$@" >game.log 2>wayland.log &
launcher=$!
for i in {1..250}; do rg -qx 'first frame presented' game.log && break; kill -0 "$launcher"; sleep .04; done
rg -qx 'first frame presented' game.log; rg -qx wayland game.log
pid=$(pgrep -P "$launcher")
sha256sum "/proc/$pid/exe" >exe.sha256
rg 'libSDL3|libvulkan|VkLayer|libdecor' "/proc/$pid/maps" >libs.maps
window(){ ctl "[pid=$pid] $*"; }
key(){ echo "wtype $*" >>actions; WAYLAND_DEBUG=client wtype -s 90 "$@" -s 60 2>>keyboard.log; }
alt(){ key -M alt -s 50 -P Return -s 60 -p Return -s 50 -m alt; }
snap(){
 local tag=$1
 sleep .20
 swaymsg -r -t get_tree >"$tag.tree"
 jq -ce --argjson p "$pid" '..|objects|select(.pid?==$p and .shell=="xdg_shell")|{id,pid,shell,type,focused,fullscreen_mode,border,rect,window_rect,deco_rect}' "$tag.tree" >"$tag.geometry"
 grim -s 1 -o HEADLESS-1 "$tag.png"
 source "$cmds/buffers.sh"
 echo "$tag $(wc -l <game.log) $(wc -l <wayland.log) $(wc -l <sdl.calls) $(stat -c %s window.gfxr)" >>phases
}
snap initial
read -r ow oh < <(jq -r '[511+.rect.width-.window_rect.width,293+.rect.height-.window_rect.height+.deco_rect.height]|@tsv' initial.geometry)
window resize set width "$ow" px height "$oh" px
snap resized
key -P b -s 2300 -p b & kbd=$!
sleep .25; snap pressed
sleep .55; snap held
wait "$kbd"; unset kbd; snap released
alt; snap fullscreen
key -k b; snap fullscreen_b
alt; snap restored
key -k b; snap fresh
key -k v; snap v
window kill
for i in {1..120}; do kill -0 "$pid" 2>/dev/null || break; sleep .05; done
if kill -0 "$pid" 2>/dev/null; then echo 'real close timed out' >&2; exit 1; fi
rc=0; wait "$launcher" || rc=$?; echo "$rc" >tracer.exit
unset pid launcher
tail -1 sdl.calls | tee tracee.exit | rg -F 'exited (status 0)'
swaymsg -rt get_tree >after.tree
