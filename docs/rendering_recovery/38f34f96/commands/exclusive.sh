#!/bin/bash
set -euo pipefail
source "${VSYNC_ENV:-.vsync/e/commands/env}"
tag=$1; shift
dir="$R/e/$tag"; mkdir "$dir"; cd "$dir"
export VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct:VK_LAYER_KHRONOS_validation
export GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_CAPTURE_FILE=$PWD/window.gfxr
unset VK_INSTANCE_LAYERS GFXRECON_CAPTURE_FILE GFXRECON_CAPTURE_FILE_TIMESTAMP
launcher=("$P/open_fragment")
if [[ $tag == baseline ]]; then
  launcher=("$R/orig/window" --shaders "$P/triangle.spv" "$(stat -c%s "$P/triangle.spv")" "$(sha256sum <"$P/triangle.spv" | cut -d' ' -f1)" "$P/color.spv" "$(stat -c%s "$P/color.spv")" "$(sha256sum <"$P/color.spv" | cut -d' ' -f1)")
fi
export LD_LIBRARY_PATH="$P/lib:$LD_LIBRARY_PATH"
stdbuf -oL "${launcher[@]}" "$@" >game.log 2>&1 &
pid=$!
reap() { if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi; wait "$pid" || echo "reaped $?" >&2; }
trap reap EXIT
for n in {1..200}; do if rg -qx 'first frame presented' game.log; then break; fi; kill -0 "$pid"; sleep .04; done
rg -qx 'first frame presented' game.log
id=$(xdotool search --pid "$pid" --name '^Tower Vulkan Window$')
xdotool windowactivate --sync "$id"; xdotool mousemove 0 0
rg 'libSDL3|libvulkan|libVkLayer|libGLX_nvidia' "/proc/$pid/maps" > modules.maps
snap() {
  local name=$1 w=$2 h=$3 m=$4 fs=$5
  sleep .22
  xwininfo -id "$id" >"$name.geometry"
  xprop -id "$id" _NET_WM_STATE _NET_FRAME_EXTENTS _MOTIF_WM_HINTS >"$name.properties"
  if ((fs)); then rg -q '_NET_WM_STATE_FULLSCREEN' "$name.properties"; else ! rg -q '_NET_WM_STATE_FULLSCREEN' "$name.properties" || return 3; fi
  rg -q "Width: $w$" "$name.geometry"; rg -q "Height: $h$" "$name.geometry"
  test "$(sed -n 's/^present_mode=//p' game.log | tail -1)" = "$m"
  local x y; x=$(awk '/Absolute upper-left X/{print $NF}' "$name.geometry"); y=$(awk '/Absolute upper-left Y/{print $NF}' "$name.geometry")
  xwd -root -silent | xwdtopnm 2>>pixels.log | pamcut -left "$x" -top "$y" -width "$w" -height "$h" | pamdepth 255 | pamtopnm >"$R/run/shot.ppm"
  pnmtopng "$R/run/shot.ppm" >"$name.png"
  tail -c "$((w*h*3))" "$R/run/shot.ppm" >"$R/run/shot.rgb"
  "$R/orig/e/fixtures/cpu_rgb" "$w" "$h" >"$R/run/ref.rgb"; cmp "$R/run/ref.rgb" "$R/run/shot.rgb"
  echo "$name $w $h $m $fs $(sha256sum <"$R/run/shot.rgb")" >>pixels.log
}
vkey() { date +%s%N >>keys.ns; xdotool key v; }
snap exclusive_latest 1280 800 1000361000 1
vkey; snap exclusive_fifo 1280 800 2 1
vkey; snap exclusive_immediate 1280 800 0 1
xdotool key alt+Return; snap decorated 720 450 0 0
xdotool key alt+Return; snap exclusive_restored 1280 800 0 1
wmctrl -ic "$id"; wait "$pid"; echo $? >exit; trap - EXIT
