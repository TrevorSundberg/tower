#!/bin/bash
set -euo pipefail
source "${BORDER_ENV:-.task/evidence/commands/env}"
tag=$1; shift
pkg=$P; [[ $tag != baseline ]] || pkg=$A
mkdir "$E/$tag"; cd "$E/$tag"
export GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_CAPTURE_FILE="$PWD/window.gfxr" GFXRECON_CAPTURE_FILE_FLUSH=true
export VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct:VK_LAYER_KHRONOS_validation
SDL_EVENT_LOGGING=2 stdbuf -oL "$pkg/open_fragment" "$@" >game.log 2>&1 &
pid=$!
trap 'if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi; wait "$pid" || true' EXIT
for i in {1..200}; do rg -qx 'first frame presented' game.log && break; kill -0 "$pid"; sleep .05; done
rg -qx 'first frame presented' game.log
id=$(xdotool search --pid "$pid" --name '^Tower Vulkan Window$')
xdotool windowactivate --sync "$id" mousemove 0 0
rg 'libSDL3|libvulkan|libVkLayer|libGLX_nvidia' "/proc/$pid/maps" > modules.maps
action() { echo "$(date +%s%N) $*" >>actions; xdotool "$@"; }
snap() {
 local name=$1 w=$2 h=$3 mode=$4 m=$5
 sleep .2
 [[ $(xdotool getactivewindow) == "$id" ]]
 xwininfo -id "$id" >"$name.geometry"
 xprop -id "$id" _NET_WM_STATE _NET_FRAME_EXTENTS _MOTIF_WM_HINTS >"$name.properties"
 rg -q "Width: $w$" "$name.geometry"; rg -q "Height: $h$" "$name.geometry"
 if (( mode >= 2 )); then rg -q _NET_WM_STATE_FULLSCREEN "$name.properties"; else
   if rg -q _NET_WM_STATE_FULLSCREEN "$name.properties"; then return 3; fi
   rg -q "_MOTIF_WM_HINTS.*= 0x2, 0x0, 0x$((1-mode))," "$name.properties"
   ext='0, 0, 0, 0'; [[ $mode != 0 ]] || ext='1, 1, 20, 5'
   rg -q "_NET_FRAME_EXTENTS.*= $ext$" "$name.properties"
 fi
 test "$(sed -n 's/^effective_window_mode=//p' game.log | tail -1)" = "$mode"
 test "$(sed -n 's/^present_mode=//p' game.log | tail -1)" = "$m"
 local x y; x=$(awk '/Absolute upper-left X/{print $NF}' "$name.geometry"); y=$(awk '/Absolute upper-left Y/{print $NF}' "$name.geometry")
 xwd -root -silent | xwdtopnm 2>>capture.log | pamcut -left "$x" -top "$y" -width "$w" -height "$h" | pamdepth 255 | pamtopnm >"$R/run/shot.ppm"
 pnmtopng "$R/run/shot.ppm" >"$name.png"
 tail -c "$((w*h*3))" "$R/run/shot.ppm" >"$R/run/shot.rgb"
 "$E/oracle/cpu_rgb" "$w" "$h" >"$R/run/ref.rgb"; cmp "$R/run/ref.rgb" "$R/run/shot.rgb"
 echo "$name $id $x $y $w $h $mode $m $(stat -c%s window.gfxr) $(sha256sum <"$R/run/ref.rgb")" >>phases
}
first=0; [[ ${1:-} != --undecorated ]] || first=1
other=$((1-first))
snap initial 720 450 "$first" 2
action windowmove "$id" 134 107
action windowsize --sync "$id" 511 293
snap resized 511 293 "$first" 2
action keydown b; sleep .62
if [[ $tag == baseline ]]; then other=$first; fi
snap held 511 293 "$other" 2
action keyup b
snap released 511 293 "$other" 2
action key alt+Return
snap fullscreen 1280 800 2 2
action key b
snap fullscreen_b 1280 800 2 2
action key v
snap fullscreen_v 1280 800 2 0
action key alt+Return
snap restored 511 293 "$other" 0
action key b
snap fresh 511 293 "$first" 0
action key v
snap fifo 511 293 "$first" 2
wmctrl -ic "$id"
wait "$pid"; trap - EXIT
gfxrecon-convert window.gfxr --output window.jsonl >convert.log 2>&1
jq -esf "$E/commands/trace.jq" window.jsonl >retirement.json
mkdir modules; gfxrecon-extract --dir modules window.gfxr >extract.log 2>&1
cmp modules/sh8 "$pkg/triangle.spv"; cmp modules/sh9 "$pkg/color.spv"
