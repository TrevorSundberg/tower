#!/bin/bash
set -euo pipefail
r=$(realpath "$1")
tag=$2
shift 2
dir="$r/evidence/$tag"; mkdir "$dir"; cd "$dir"
cmds="$r/evidence"; app="$r/game/Tower shaders"; sys="$r/sys"; lib="$sys/usr/lib/x86_64-linux-gnu"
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
 kill "$spid" 2>/dev/null || :; wait "$spid" || :
 echo "$rc" >harness.exit; exit "$rc"
}
trap cleanup EXIT
for i in {1..100}; do sockets=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock); displays=("$XDG_RUNTIME_DIR"/wayland-*); [[ -S ${sockets[0]} && -S ${displays[0]} ]] && break; kill -0 "$spid"; sleep .05; done
export SWAYSOCK=${sockets[0]} WAYLAND_DISPLAY=$(basename "${displays[0]}")
ctl(){ echo "$*" >>actions; swaymsg -r "$*" | tee -a controls | jq -e 'length>0 and all(.[];.success)' >/dev/null; }
ctl 'workspace 1'
# A fixed frame policy keeps the before/after draw extents identical.
unset VK_INSTANCE_LAYERS WAYLAND_DEBUG SDL_EVENT_LOGGING
export LP_NUM_THREADS=${LP_NUM_THREADS:-2}
for sample in "$@"; do
 variant=${sample##*-}; app="$r/$variant/Tower shaders"
 [[ ! -d "$r/sanitized/$variant" ]] || app="$r/sanitized/$variant"
 entry=open_fragment; [[ $sample != castle* ]] || entry=open
 /usr/bin/time -f '%e %U %S %M %w %c %x' -o "$sample.time" "$app/$entry" --frames 150 >"$sample.log" 2>&1 &
 launcher=$!
 for i in {1..200}; do
   rg -qx 'first frame presented' "$sample.log" && break
   if ! kill -0 "$launcher" 2>/dev/null; then wait "$launcher"; exit 1; fi; sleep .02
 done
 rg -qx 'first frame presented' "$sample.log"
 pid=$(pgrep -P "$launcher"); rg 'Threads|Cpus_allowed_list' "/proc/$pid/status" >"$sample.status"
 rg 'libSDL3|libvulkan|libclang_rt' "/proc/$pid/maps" >"$sample.maps"
 ctl "[pid=$pid] resize set width 515 px height 320 px"
 sleep .12
 for j in 1 2 3 4; do
   wtype -s 60 -k b -s 30; sleep .10
   swaymsg -r -t get_tree | jq -ce --argjson p "$pid" '..|objects|select(.pid?==$p and .shell=="xdg_shell")|{border,rect,window_rect,deco_rect}' >>"$sample.geometry"
 done
 grim -s 1 -o HEADLESS-1 "$sample.png"
 wait "$launcher"; unset launcher pid
 rg -qx 'presented_frames=150' "$sample.log"
 rg '^effective_window_mode=' "$sample.log" | uniq | paste -sd' ' - | rg -qx 'effective_window_mode=0 effective_window_mode=1 effective_window_mode=0 effective_window_mode=1 effective_window_mode=0'
 jq -se 'map([.window_rect.width,.window_rect.height])==[[515,320],[511,293],[515,320],[511,293]]' "$sample.geometry"
done
