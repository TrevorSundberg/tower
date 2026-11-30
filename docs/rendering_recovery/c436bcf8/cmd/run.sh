#!/bin/bash
set -euo pipefail
source "${ENVFILE:?}"
cmd=$(cd "$(dirname "$0")" && pwd)
app=$(realpath "$1"); dest=$(realpath -m "$2"); scenario=$3
mkdir "$dest"; cd "$dest"
export XDG_RUNTIME_DIR=$(mktemp -d) XDG_DATA_DIRS="$w/sys/usr/share:/usr/share" XDG_SESSION_TYPE=wayland
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=2 WLR_LIBINPUT_NO_DEVICES=1
unset WAYLAND_DISPLAY DISPLAY SWAYSOCK SDL_VIDEO_DRIVER SDL_VIDEODRIVER
jq --arg lib "$w/sys/usr/lib/x86_64-linux-gnu/libvulkan_lvp.so" '.ICD.library_path=$lib' "$w/sys/usr/share/vulkan/icd.d/lvp_icd.x86_64.json" >lvp.json
export VK_ICD_FILENAMES="$dest/lvp.json" VK_LAYER_PATH="$w/sys/usr/share/vulkan/explicit_layer.d" LP_NUM_THREADS=${LP_NUM_THREADS:-4}
lib="$MODERN_SYS/usr/lib/x86_64-linux-gnu"
stamp(){ date +%s.%N | paste -d' ' - <(echo "$*") >>times; }
"$lib/ld-linux-x86-64.so.2" --library-path "$lib:$LD_LIBRARY_PATH" "$MODERN_SYS/usr/bin/sway" --unsupported-gpu -d -c "$cmd/sway.conf" >sway.log 2>&1 &
sp=$!; pid=; launch=
cleanup(){ set +e; if [[ -n ${launch:-} ]]; then kill -CONT "$launch" 2>/dev/null; fi; if [[ -n $pid ]] && kill -0 "$pid" 2>/dev/null; then stamp "supervisor killed $pid"; kill -KILL "$pid"; fi
 if [[ -n $launch ]]; then wait "$launch"; echo "$?" >cleanup-launcher.rc; fi
 kill "$sp"; wait "$sp"; rm -r "$XDG_RUNTIME_DIR"; }
trap cleanup EXIT
for ((i=0;i<100;i++)); do sock=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock); disp=("$XDG_RUNTIME_DIR"/wayland-*); [[ -S ${sock[0]} && -S ${disp[0]} ]] && break; kill -0 "$sp"; sleep .05; done
export SWAYSOCK=${sock[0]} WAYLAND_DISPLAY=$(basename "${disp[0]}")
ctl(){ stamp "$*"; swaymsg -r "$*" |tee -a controls|jq -e 'length>0 and all(.[];.success)' >/dev/null; }
ctl 'workspace 2'
swaymsg -r -t get_outputs >outputs; grim -s 1 -o HEADLESS-1 blank.png
export VK_LAYER_SETTINGS_PATH="$cmd" VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct:VK_LAYER_KHRONOS_validation
export VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT
export GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_CAPTURE_FILE="$dest/window.gfxr"
if [[ ${LAYERS:-1} == 0 ]]; then unset VK_INSTANCE_LAYERS VK_LAYER_ENABLES; fi
trace=(); if [[ ${TRACE:-1} == 1 ]]; then trace=(ltrace -ttt -T -A 6 -o calls -F "$cmd/sdl.conf" -e 'SDL_PollEvent+SDL_GetWindowFlags+SDL_SyncWindow+SDL_SetWindowFullscreen*+SDL_HideWindow+SDL_ShowWindow+vkAcquireNextImageKHR+vkWaitForFences+vkQueueSubmit+vkQueuePresentKHR+vkDeviceWaitIdle+vkDestroy*+SDL_DestroyWindow'); fi
stamp launch
buf=(); if ((${#trace[@]})); then buf=(stdbuf -oL); fi
WAYLAND_DEBUG=client "${buf[@]}" "${trace[@]}" /bin/sh "$app/open_fragment" >game.log 2>wire & launch=$!
pid=$launch; if ((${#trace[@]})); then for ((i=0;i<80;i++)); do pid=$(pgrep -P "$launch") && break; sleep .02; done; fi
for ((i=0;i<240;i++)); do rg -qx 'first frame presented' game.log && break; kill -0 "$pid"; sleep .05; done
rg -qx 'first frame presented' game.log
cat /proc/"$pid"/maps >libs.maps
snap(){ local tag=$1; sleep .35; stamp "$tag"; swaymsg -t get_tree -r | jq -ce --argjson p "$pid" '.nodes[]|select(.type=="output")|.name as $o|..|objects|select(.pid?==$p and .shell=="xdg_shell")|{output:$o,id,pid,focused,fullscreen_mode,rect,window_rect,deco_rect}' >"$tag.json"
 if [[ ! -f unrelated.outputs ]]; then grim -s 1 -o HEADLESS-1 "$tag.A.png"; fi; if [[ $(jq -r .output "$tag.json") == HEADLESS-2 ]]; then grim -s 1.5 -o HEADLESS-2 "$tag.B.png"; fi; }
key(){ stamp Alt+Return; wtype -s 80 -M alt -s 50 -P Return -s 60 -p Return -s 50 -m alt; }
window(){ ctl "[pid=$pid] $*"; }
snap initial
read -r dw dh < <(jq -r '[.rect.width-.window_rect.width,.rect.height-.window_rect.height+.deco_rect.height]|@tsv' initial.json)
window resize set width "$((511+dw))" px height "$((293+dh))" px; window move position 66 px 77 px
snap odd; key; snap full
if [[ $scenario == unrelated ]]; then ctl "output HEADLESS-1 disable"; sleep .2; swaymsg -t get_outputs -r >unrelated.outputs; 
elif [[ $scenario != control ]]; then
 observer=; if [[ $scenario == migration ]]; then start=$(wc -l <wire); (bash "$cmd/first.sh" migrate-transition 2400x1500 "$pid" "$launch" "$start" "$cmd" && bash "$cmd/first.sh" migrate-native 1600x1000 "$pid" "$launch" "$start" "$cmd") & observer=$!; fi
 ctl "output HEADLESS-2 disable"; if [[ -n $observer ]]; then wait "$observer"; fi; snap migrated; fi
if [[ $scenario == hiddenmap ]]; then ctl 'for_window [title="^Tower Vulkan Window$"] move absolute position 1666 px 205 px'; fi
watch=; if [[ $scenario == first ]]; then bash "$cmd/first.sh" first-restored 511x293 "$pid" "$launch" "$(wc -l <wire)" "$cmd" & watch=$!; fi
key; if [[ -n $watch ]]; then wait "$watch"; fi; snap restored
if [[ $scenario == first ]]; then bash "$cmd/first.sh" first-resized 613x347 "$pid" "$launch" "$(wc -l <wire)" "$cmd" & watch=$!; fi
window resize set width "$((613+dw))" px height "$((347+dh))" px; if [[ -n $watch ]]; then wait "$watch"; fi; snap resized
if [[ $scenario == forcehidden ]]; then window move absolute position 1770 px 230 px; snap hidden; fi
cat /proc/"$pid"/stat >before.stat; sleep .6; cat /proc/"$pid"/stat >after.stat
stamp close; window kill
if ! timeout 6 tail --pid="$pid" -s .02 -f /dev/null; then stamp 'close deadline missed'; cat /proc/"$pid"/wchan >wchan; exit 124; fi
stamp exit; rc=0; wait "$launch" || rc=$?; echo "$rc" >launcher.rc; launch=; pid=
if ((${#trace[@]})); then rg 'exited \(status 0\)' calls; fi
test "$rc" = 0
swaymsg -r -t get_tree >after.tree
