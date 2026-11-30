#!/bin/bash
set -euo pipefail
source "$W/evidence/commands/env.sh"
tag=${1:?unique evidence directory}
mkdir "$E/$tag"; cd "$E/$tag"
export VK_LAYER_PATH="$T/usr/share/vulkan/explicit_layer.d" VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct
export GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_CAPTURE_FILE="$PWD/window.gfxr"
unset GFXRECON_CAPTURE_TRIGGER
launcher="Z:${P//\//\\}\\Open Shader.cmd"
xset q > keyboard.txt
timeout 110 "$WINELOADER" cmd /d /c call "$launcher" >game.log 2>stderr.log & job=$!
id=
cleanup() {
    if [[ -n $id ]] && xdotool getwindowname "$id" >/dev/null 2>&1; then
        xdotool keyup v
        xdotool windowactivate --sync "$id" key alt+F4
    fi
    wait "$job" || echo "cleanup exit $?" >&2
}
trap cleanup EXIT
for i in {1..700}; do
    if rg -q 'first frame presented' game.log; then break; fi
    kill -0 "$job"; sleep .08
done
rg -q 'first frame presented' game.log
id=$(xdotool search --onlyvisible --name '^Tower Vulkan Window$')
[[ "$id" =~ ^[0-9]+$ ]]
xprop -id "$id" WM_CLASS _NET_WM_PID > window.txt
winepid=$(awk '/_NET_WM_PID/ {print $NF}' window.txt)
rg -i 'tower_vulkan_window.exe|SDL3.dll|vulkan|nvidia|winex11|gfxreconstruct' "/proc/$winepid/maps" > modules.maps
xdotool windowactivate --sync "$id" windowmove --sync "$id" 126 100
xdotool mousemove 4 4
stamp() { echo "$(date +%s%N) $* focus=$(xdotool getactivewindow) id=$id" >> input.log; test "$(xdotool getactivewindow)" = "$id"; }
capture() {
    local phase=$1 x y w h
    sleep .35
    stamp "$phase"
    xwininfo -id "$id" > "$phase.geometry"
    xprop -id "$id" _NET_WM_STATE _NET_FRAME_EXTENTS > "$phase.properties"
    rg -q 'Map State: IsViewable' "$phase.geometry"
    x=$(awk '/Absolute upper-left X/ {print $NF}' "$phase.geometry")
    y=$(awk '/Absolute upper-left Y/ {print $NF}' "$phase.geometry")
    w=$(awk '/Width:/ {print $NF}' "$phase.geometry")
    h=$(awk '/Height:/ {print $NF}' "$phase.geometry")
    xwd -root -silent | xwdtopnm 2>>capture.log | pamcut -left "$x" -top "$y" -width "$w" -height "$h" | pamdepth 255 | pamtopnm > "$W/shot.ppm"
    pnmtopng "$W/shot.ppm" > "$phase.png"
    tail -c "$((w*h*3))" "$W/shot.ppm" > "$W/shot.rgb"
    "$E/oracle/cpu_rgb" "$w" "$h" > "$W/expected.rgb"
    cmp "$W/expected.rgb" "$W/shot.rgb"
    printf '%s %d %d %d %d %s\n' "$phase" "$x" "$y" "$w" "$h" "$(sha256sum < "$W/shot.rgb" | cut -d' ' -f1)" >> pixels.txt
}
capture initial
stamp down; xdotool keydown v; sleep 1.3; capture held
stamp up; xdotool keyup v; capture released
stamp second; xdotool key v; capture fifo
stamp resize; xdotool windowsize --sync "$id" 511 293; capture resized
stamp fullscreen-request; xdotool key alt+Return; sleep .5; capture fullscreen
rg -q _NET_WM_STATE_FULLSCREEN fullscreen.properties
stamp restore-request; xdotool key alt+Return; sleep .5; capture restored
if rg -q _NET_WM_STATE_FULLSCREEN restored.properties; then exit 4; fi
stamp close; xdotool key alt+F4
rc=0; wait "$job" || rc=$?; trap - EXIT; echo "$rc" > exit; test "$rc" -eq 0
test -s window.gfxr
