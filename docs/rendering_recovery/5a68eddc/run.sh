#!/bin/bash
set -euo pipefail
b=$1
e=$b/evidence
cd "$b/external"
exec > "$e/observer.log" 2>&1
set -x
app="$b/Relocated castle"
m=$b/modern
ml=$m/usr/lib/x86_64-linux-gnu
export LD_LIBRARY_PATH="$b/book/usr/lib/x86_64-linux-gnu"
export PATH="$b/book/usr/bin:/usr/local/bin:/usr/bin:/bin"
export XDG_RUNTIME_DIR="$b/runtime" XDG_SESSION_TYPE=wayland
export XDG_DATA_DIRS="$m/usr/share:$b/book/usr/share:/usr/share"
unset DISPLAY WAYLAND_DISPLAY SWAYSOCK
export SDL_VIDEO_DRIVER=wayland VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json
env WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=gles2 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD129 "$ml/ld-linux-x86-64.so.2" --library-path "$ml:$LD_LIBRARY_PATH" "$m/usr/bin/sway" --unsupported-gpu -d -c "$e/sway.conf" > "$e/sway.log" 2>&1 &
sp=$!
finish(){
  r=$?; set +e
  if [[ -n ${pid:-} ]]; then kill -TERM "$pid" 2>/dev/null; wait "$pid"; fi
  kill -TERM "$sp" 2>/dev/null
  wait "$sp"; echo "$?" >"$e/sway.exit"
  exit "$r"
}
trap finish EXIT
for ((i=0;i<100;i++)); do
  if rg -q 'Running compositor on wayland display' "$e/sway.log"; then break; fi
  kill -0 "$sp"; sleep .05
done
for marker in 'Creating GLES2 renderer' 'EGL vendor: NVIDIA' 'Created GBM allocator with backend nvidia' 'Using DRM node /dev/dri/renderD129'; do rg -F "$marker" "$e/sway.log"; done
ss=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock); export SWAYSOCK=${ss[0]}
for s in "$XDG_RUNTIME_DIR"/wayland-*; do if [[ -S $s ]]; then export WAYLAND_DISPLAY=${s##*/}; break; fi; done
: "${WAYLAND_DISPLAY:?missing socket}"
swaymsg -r 'seat seat0 cursor set 540 365'
snap(){
  swaymsg -rt get_outputs >"$e/$1.outputs"
  swaymsg -rt get_tree >"$e/$1.tree"
  grim -o HEADLESS-1 "$e/$1.png"
}
sleep .35
snap before
"$app/open" --list-display-modes > "$e/list.txt" 2>&1
rg -Fx wayland "$e/list.txt"
tuple=$(awk '$1=="current"{w=$2;h=$3}$1=="--exclusive"{if(first=="")first=$0;if($2!=w || $3!=h){non=$0;exit}} END{print (non!=""?non:first)}' "$e/list.txt")
rg -Fx -- "$tuple" "$e/list.txt" > "$e/selected.txt"
read -ra args <<< "$tuple"
stdbuf -oL "$app/open" "${args[@]}" --frames 240 > "$e/game.log" 2>&1 &
pid=$!
for ((i=0;i<200;i++)); do
  if rg -qx 'first frame presented' "$e/game.log"; then break; fi
  kill -0 "$pid"; sleep .02
done
rg -Fx 'first frame presented' "$e/game.log"
rg -F '/Relocated castle/' "/proc/$pid/maps" > "$e/installed.maps"
sha256sum "/proc/$pid/exe" "$app/lib/libSDL3.so.0" > "$e/installed.live.sha256"
rg -F "$app/lib/libSDL3.so.0" "$e/installed.maps"
sleep .18
snap during
jq -e --argjson pid "$pid" '..|objects|select(.pid?==$pid and .shell=="xdg_shell" and .visible and .focused)|{id,pid,name,app_id,rect,window_rect,fullscreen_mode,shell,focused,visible}' "$e/during.tree" >"$e/window.json"
wait "$pid" && rc=0 || rc=$?
unset pid; echo "$rc" > "$e/game.exit"; test "$rc" = 0
sleep .25
snap after
set +e
"$app/open" --exclusive 1 1 60 1 --frames 1 >"$e/unavailable.log" 2>&1
rc=$?
set -e
echo "$rc" >"$e/unavailable.exit"
test "$rc" = 1
rg -Fx 'requested exclusive resolution and refresh unavailable' "$e/unavailable.log"
cmp "$e/before.outputs" "$e/after.outputs"
cmp "$e/before.tree" "$e/after.tree"
cmp "$e/before.png" "$e/after.png"
rg -Fx 'effective_window_mode=3' "$e/game.log"
rg -Fx 'presented_frames=240' "$e/game.log"
