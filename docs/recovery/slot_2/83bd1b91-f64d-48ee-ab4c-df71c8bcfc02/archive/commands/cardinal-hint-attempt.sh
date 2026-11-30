#!/bin/bash
set -euo pipefail
source "${BORDER_ENV:-.task/evidence/commands/env}"
mkdir "$E/refused"; cd "$E/refused"
export VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct:VK_LAYER_KHRONOS_validation
export GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_CAPTURE_FILE="$PWD/window.gfxr" GFXRECON_CAPTURE_FILE_FLUSH=true
SDL_EVENT_LOGGING=2 stdbuf -oL "$P/open_fragment" >game.log 2>&1 &
pid=$!
trap 'if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi; wait "$pid" || true' EXIT
for i in {1..200}; do rg -qx 'first frame presented' game.log && break; kill -0 "$pid"; sleep .03; done
rg -qx 'first frame presented' game.log
id=$(xdotool search --pid "$pid" --name '^Tower Vulkan Window$')
xdotool windowactivate --sync "$id" windowmove "$id" 134 107 windowsize --sync "$id" 511 293 mousemove 0 0
props() { xprop -id "$id" _NET_FRAME_EXTENTS _MOTIF_WM_HINTS _NET_WM_STATE >"$1.properties"; xwininfo -id "$id" >"$1.geometry"; }
sleep .2; props initial
xprop -id "$id" -f _MOTIF_WM_HINTS 32x -set _MOTIF_WM_HINTS "2,0,0,0,0"
sleep .35; props external
rg -q '_NET_FRAME_EXTENTS.*= 0, 0, 0, 0' external.properties
stat -c%s window.gfxr >before.bytes
xdotool key b; sleep .4; props after
rg -qx 'ungranted_window_mode=0' game.log
test "$(sed -n 's/^effective_window_mode=//p' game.log|tail -1)" = 1
cmp external.properties after.properties
x=$(awk '/Absolute upper-left X/{print $NF}' after.geometry); y=$(awk '/Absolute upper-left Y/{print $NF}' after.geometry)
xwd -root -silent | xwdtopnm 2>capture.log | pamcut -left "$x" -top "$y" -width 511 -height 293 | pamdepth 255 | pamtopnm >"$R/run/refused.ppm"
pnmtopng "$R/run/refused.ppm" >after.png
tail -c $((511*293*3)) "$R/run/refused.ppm" >"$R/run/refused.rgb"
"$E/oracle/cpu_rgb" 511 293 | cmp - "$R/run/refused.rgb"
wmctrl -ic "$id"; wait "$pid"; trap - EXIT
gfxrecon-convert window.gfxr --output window.jsonl >convert.log 2>&1
jq -esf "$E/commands/trace.jq" window.jsonl >retirement.json
head -c "$(cat before.bytes)" window.gfxr >"$R/run/prefix.gfxr"
gfxrecon-convert "$R/run/prefix.gfxr" --output "$R/run/prefix.jsonl" >>convert.log 2>&1
for f in "$R/run/prefix.jsonl" window.jsonl; do
 jq -sr '[.[]|.vkFunc?|select(.name=="vkQueuePresentKHR" and .return=="VK_SUCCESS")]|[length,.[-1].args.pPresentInfo.pSwapchains[0]]|@tsv' "$f" >>presents
done
awk 'NR==1{n=$1;h=$2}NR==2{if ($1<=n || h!=$2) exit 1}' presents
