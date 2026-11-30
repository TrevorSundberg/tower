#!/bin/bash
set -euo pipefail
b=$1
e=$b/e
cd "$b/external"
exec > "$e/observer.log" 2>&1
PS4='+ $(date -u +%T.%3N) '
set -x
m=$b/modern
ml=$m/usr/lib/x86_64-linux-gnu
export LD_LIBRARY_PATH=$b/book/usr/lib/x86_64-linux-gnu
export PATH=$b/book/usr/bin:/usr/local/bin:/usr/bin:/bin
export XDG_RUNTIME_DIR=$b/runtime XDG_SESSION_TYPE=wayland
export XDG_DATA_DIRS=$m/usr/share:$b/book/usr/share:/usr/share
export XDG_CACHE_HOME=$b/cache
unset DISPLAY SWAYSOCK WAYLAND_DISPLAY
export VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json SDL_VIDEO_DRIVER=wayland
app="$b/Relocated castle"
sw=("$ml/ld-linux-x86-64.so.2" --library-path "$ml:$LD_LIBRARY_PATH" "$m/usr/bin/sway")
"${sw[@]}" --version
env WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=gles2 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD129 "${sw[@]}" --unsupported-gpu -d -c "$e/sway.conf" > "$e/sway.log" 2>&1 &
sp=$!
finish(){
  rc=$?
  set +e
  if [[ ${pid:-} ]]; then kill -TERM "$pid"; wait "$pid"; fi
  if kill -0 "$sp" 2>/dev/null; then kill -TERM "$sp"; fi
  wait "$sp"; echo "$?" > "$e/sway.exit"
  exit "$rc"
}
trap finish EXIT
for ((i=0;i<150;i++)); do
  if rg -q 'Running compositor on wayland display' "$e/sway.log"; then break; fi
  kill -0 "$sp"; sleep .04
done
for marker in 'Creating GLES2 renderer' 'EGL vendor: NVIDIA' 'Created GBM allocator with backend nvidia' 'Using DRM node /dev/dri/renderD129'; do rg -F "$marker" "$e/sway.log"; done
ss=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock); export SWAYSOCK=${ss[0]}
test -S "$SWAYSOCK"
for s in "$XDG_RUNTIME_DIR"/wayland-*; do if [[ -S $s ]]; then export WAYLAND_DISPLAY=${s##*/}; break; fi; done
: "${WAYLAND_DISPLAY:?missing socket}"
swaymsg -rt get_version > "$e/sway-version.json"
snap(){
  swaymsg -rt get_outputs > "$e/$1.outputs"
  swaymsg -rt get_tree > "$e/$1.tree"
  grim -o HEADLESS-1 "$e/$1.png"
}
swaymsg -r 'seat seat0 cursor set 540 365'
sleep .35
snap before
env WAYLAND_DEBUG=client VK_LAYER_PATH="$b/book/usr/share/vulkan/explicit_layer.d" VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct GFXRECON_CAPTURE_FILE="$e/game.gfxr" GFXRECON_CAPTURE_FILE_TIMESTAMP=false stdbuf -oL "$app/open" --desktop --frames 1080 > "$e/game.log" 2>"$e/game.stderr" &
pid=$!
for ((i=0;i<200;i++)); do
  if rg -qx 'first frame presented' "$e/game.log"; then break; fi
  kill -0 "$pid"; sleep .03
done
rg -Fx 'first frame presented' "$e/game.log"
rg -F '/Relocated castle/' "/proc/$pid/maps" > "$e/installed.maps"
sha256sum "/proc/$pid/exe" "$app/lib/libSDL3.so.0" > "$e/installed.live.sha256"
observe(){
  local stage=$1 width=$2 height=$3
  for ((attempt=0; attempt<100; attempt++)); do
    kill -0 "$pid"
    if swaymsg -rt get_tree | jq -e --argjson p "$pid" --argjson w "$width" --argjson h "$height" '..|objects|select(.pid?==$p and .visible and .fullscreen_mode==1 and .window_rect.width==$w and .window_rect.height==$h)' >/dev/null; then break; fi
    sleep .04
  done
  sleep .15
  snap "$stage"
  cat "/proc/$pid/stat" > "$e/$stage.procstat"
  wc -l "$e/game.log" "$e/game.stderr" > "$e/$stage.start-lines"
  for ((i=0;i<40;i++)); do
    sleep .09; grim -o HEADLESS-1 "$e/$stage-next.png"
    if ! cmp -s "$e/$stage.png" "$e/$stage-next.png"; then break; fi
  done
  if cmp -s "$e/$stage.png" "$e/$stage-next.png"; then echo "No changed pixels: $stage"; return 1; fi
  wc -l "$e/game.log" "$e/game.stderr" > "$e/$stage.end-lines"
}
mode(){
  local stage=$1 mode=$2
  swaymsg -r "output HEADLESS-1 mode --custom $mode" |tee "$e/$stage.reply"
  jq -e 'length==1 and .[0].success' "$e/$stage.reply"
  swaymsg -rt get_outputs > "$e/$stage.immediate.outputs"
}
observe initial 640 400
mode change 912x517@60Hz
observe changed 912 517
mode restore 640x400@60Hz
observe restored 640 400
for ((i=0;i<450;i++)); do
  if ! kill -0 "$pid" 2>/dev/null; then break; fi
  sleep .05
done
if kill -0 "$pid" 2>/dev/null; then echo 'Process did not exit within observation deadline'; exit 1; fi
rc=0; wait "$pid" || rc=$?; unset pid
echo "$rc" > "$e/game.exit"
sleep .4
snap after
swaymsg -r exit
test "$rc" = 0
