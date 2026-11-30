#!/bin/bash
set -euo pipefail
source "$W/out/commands/env.sh"
tag=$1; shift
N="$W/out/$tag"; mkdir "$N"; cd "$N"
note=$(xdotool search --onlyvisible --class notepad | tail -1)
test -n "$note"
xdotool windowactivate --sync "$note"
xprop -id "$note" WM_CLASS _NET_WM_NAME _NET_WM_PID > notepad.prop
action() { printf '%s ' "$(date +%s%N)" >> input; printf '%q ' "$@" >> input; echo >>input; "$@"; }
l="Z:${P//\//\\}\\Open Shader.cmd"
client=(env SDL_EVENT_LOGGING=2 WINEDEBUG=fixme-all,+debugstr VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct GFXRECON_CAPTURE_FILE_FLUSH=true GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_CAPTURE_FILE="$PWD/window.gfxr" "$WINELOADER" cmd /d /c call "$l" "$@" --frames 9000)
printf '%q ' timeout -k 2 110 "${client[@]}" > launcher.cmdline
timeout -k 2 110 "${client[@]}" >game.log 2>stderr.log & job=$!
finish() { if kill -0 "$job" 2>/dev/null; then xdotool keyup v Alt_L Return Tab; if [[ -n ${id:-} ]]; then xdotool windowactivate "$id" key alt+F4; fi; wait "$job" || echo "game rc=$?" >&2; fi; }
trap finish EXIT
for i in {1..500}; do rg -q 'first frame presented' game.log && break; kill -0 "$job"; sleep .05; done
rg -q 'first frame presented' game.log
id=$(xdotool search --onlyvisible --name '^Tower Vulkan Window$')
pid=$(xprop -id "$id" _NET_WM_PID | awk '{print $NF}')
np=$(xprop -id "$note" _NET_WM_PID | awk '{print $NF}')
echo "game_xid=$id game_lpid=$pid note_xid=$note note_lpid=$np launch=$job" > processes
ps -o pid,ppid,comm,args -p "$pid,$np,$job" >> processes
rg -i 'tower_vulkan_window.exe|SDL3.dll|winevulkan|libvulkan|libnvidia|winex11|gfxreconstruct' "/proc/$pid/maps" > modules.maps
mark() { echo "$1 $(date +%s%N) $(stat -c%s window.gfxr) $(stat -c%s stderr.log)" >>marks; }
snap() {
    local p=$1
    mark "$p"
    "$WINELOADER" "$W/build/foreground.exe" | tr -d '\r' > "$p.win"
    xprop -root _NET_ACTIVE_WINDOW >"$p.prop"
    xprop -id "$id" WM_STATE _NET_WM_STATE _NET_WM_PID _NET_FRAME_EXTENTS >> "$p.prop"
    xwininfo -id "$id" >"$p.geom"
    xrandr --verbose > "$p.randr"
    cat "/proc/$pid/stat" >"$p.stat"
}
shot() {
    local p=$1 x y w h
    read -r x y w h < <(awk '/Absolute upper-left [XY]|Width:|Height:/{print $NF}' "$p.geom" | paste -sd' ')
    xwd -root -silent | xwdtopnm 2>>screenshot.log | pamcut -left "$x" -top "$y" -width "$w" -height "$h" | pamdepth 255 | pamtopnm >"$W/sample.ppm"
    pnmtopng "$W/sample.ppm" >"$p.png"
    tail -c "$((w*h*3))" "$W/sample.ppm" >"$W/sample.rgb"
    "$W/accepted/oracle/cpu_rgb" "$w" "$h" >"$W/ref.rgb"
    sha256sum <"$W/sample.rgb" | awk -v p="$p" -v w="$w" -v h="$h" '{print p,w,h,$1}' >>pixels
    cmp "$W/sample.rgb" "$W/ref.rgb"
}
active() { local i; for i in {1..100}; do [[ $(xdotool getactivewindow) == "$1" ]] && return; sleep .03; done; return 1; }
toggle() { mark "$1"; action xdotool key --delay 60 alt+Return; sleep .55; }
switch_focus() { mark "$1"; action xdotool keydown Alt_L key Tab sleep .16 keyup Alt_L; }
active "$id"
sleep .35
snap initial; shot initial
toggle toggle_out
snap windowed
action xdotool windowmove --sync "$id" 126 100 windowsize --sync "$id" 511 293
sleep .5
snap resized; shot resized
toggle toggle_in
snap full; shot full
mark v_down
action xdotool keydown v
sleep .55
snap held
switch_focus lose
active "$note"
mark note_active
action xdotool keyup v
action xdotool key v Return
sleep .5
snap away_start
xwd -root -silent | xwdtopnm 2>>screenshot.log | pnmtopng >away.png
sleep 1.5
snap away_end
switch_focus regain
active "$id"
sleep .65
snap back; shot back
mark fresh_v
action xdotool key v
sleep .45
snap fresh; shot fresh
toggle restore_request
snap restored; shot restored
cmp resized.png restored.png
mark close
action xdotool key alt+F4
rc=0; wait "$job" || rc=$?
mark exit; echo "$rc" >exit; test "$rc" = 0
xrandr --verbose >final.randr
