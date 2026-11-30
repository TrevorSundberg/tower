#!/bin/bash
set -euo pipefail
b=$1
name=$2
arm=${name%-*}
observer=${name#*-}
e=$b/out/$name
mkdir -m700 "$e"
cd "$b/external"
exec >"$e/observer.log" 2>&1
PS4='+ ${EPOCHREALTIME} '
set -x
m=$b/modern
ml=$m/usr/lib/x86_64-linux-gnu
export LD_LIBRARY_PATH=$b/book/usr/lib/x86_64-linux-gnu PATH=$b/book/usr/bin:/usr/local/bin:/usr/bin:/bin
export XDG_RUNTIME_DIR
XDG_RUNTIME_DIR=$(mktemp -d /tmp/sway-8e9e7cda.XXXXXXXX)
export XDG_SESSION_TYPE=wayland XDG_DATA_DIRS=$m/usr/share:$b/book/usr/share:/usr/share XDG_CACHE_HOME=$b/cache-$name
unset DISPLAY SWAYSOCK WAYLAND_DISPLAY
export VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json SDL_VIDEO_DRIVER=wayland
sw=("$ml/ld-linux-x86-64.so.2" --library-path "$ml:$LD_LIBRARY_PATH" "$m/usr/bin/sway")
"${sw[@]}" --version
env WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=gles2 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD129 "${sw[@]}" --unsupported-gpu -d -c "$b/out/sway.conf" >"$e/sway.log" 2>&1 &
sp=$!
finish(){
  rc=$?
  set +e
  if [[ ${pid:-} ]]; then kill -TERM "$pid"; wait "$pid"; echo "$?" >"$e/game.cleanup.exit"; fi
  if kill -0 "$sp" 2>/dev/null; then kill -TERM "$sp"; fi
  wait "$sp"; sc=$?; echo "$sc" >"$e/sway.exit"
  if ((rc==0 && sc!=0)); then rc=$sc; fi
  rmdir "$XDG_RUNTIME_DIR" || ls -l "$XDG_RUNTIME_DIR"
  echo "$rc" >"$e/observer.exit"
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
swaymsg -rt get_version >"$e/sway-version.json"
snap(){
  swaymsg -rt get_outputs >"$e/$1.outputs"
  swaymsg -rt get_tree >"$e/$1.tree"
}
swaymsg -r 'seat seat0 cursor set 540 365'
sleep .35
snap before
grim -o HEADLESS-1 "$e/before.png"
app="$b/Relocated castle"
begin=$(date +%s%3N)
env WAYLAND_DEBUG=client VK_LAYER_PATH="$b/book/usr/share/vulkan/explicit_layer.d" VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct GFXRECON_CAPTURE_FILE="$e/game.gfxr" GFXRECON_CAPTURE_FILE_TIMESTAMP=false stdbuf -oL "$app/open" --desktop --frames 1080 >"$e/game.log" 2>"$e/game.stderr" &
pid=$!
for ((i=0;i<150;i++)); do
  if rg -qx 'first frame presented' "$e/game.log"; then break; fi
  kill -0 "$pid"; sleep .02
done
rg -Fx 'first frame presented' "$e/game.log"
rg -F '/Relocated castle/' "/proc/$pid/maps" >"$e/installed.maps"
sha256sum "/proc/$pid/exe" "$app/lib/libSDL3.so.0" >"$e/installed.live.sha256"
at(){
  local target=$1 delay now
  now=$(date +%s%3N)
  delay=$((begin+target-now))
  if ((delay<=0)); then echo "missed deadline $target by $((-delay)) ms"; return 1; fi
  sleep "$(printf '%d.%03d' $((delay/1000)) $((delay%1000)))"
}
mark(){
  printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$(($(date +%s%3N)-begin))" "$(wc -l <"$e/game.stderr")" >>"$e/events.tsv"
}
sample(){
  local target=$1
  at "$((target-100))"
  snap "sample-$target"
  at "$target"
  kill -0 "$pid"
  mark "$target" start
  if [[ $observer == capture ]]; then
    WAYLAND_DEBUG=client grim -o HEADLESS-1 "$e/sample-$target.png" 2>"$e/grim-$target.stderr"
  fi
  mark "$target" end
  at "$((target+100))"
  mark "$target" after
}
mode(){
  local target=$1 mode=$2
  at "$target"
  mark "$target" mode-start
  if [[ $arm == resize ]]; then
    swaymsg -r "output HEADLESS-1 mode --custom $mode" >"$e/mode-$target.reply"
    jq -e 'length==1 and .[0].success' "$e/mode-$target.reply"
  fi
  swaymsg -rt get_outputs >"$e/mode-$target.outputs"
  mark "$target" mode-end
}
sample 650
mode 1895 912x517@60Hz
sample 2490
mode 3459 640x400@60Hz
sample 4250
sample 5900
for ((i=0;i<500;i++)); do
  if ! kill -0 "$pid" 2>/dev/null; then break; fi
  sleep .05
done
if kill -0 "$pid" 2>/dev/null; then echo 'game exceeded observation deadline'; exit 1; fi
rc=0; wait "$pid" || rc=$?; unset pid
echo "$rc" >"$e/game.exit"
mark exit reaped
sleep .4
snap after
grim -o HEADLESS-1 "$e/after.png"
cmp "$e/before.png" "$e/after.png"
cmp "$e/before.outputs" "$e/after.outputs"
test "$rc" = 0
