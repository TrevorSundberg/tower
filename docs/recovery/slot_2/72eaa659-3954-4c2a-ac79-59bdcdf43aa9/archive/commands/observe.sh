#!/bin/bash
set -euo pipefail
: "${W:?directory containing kit, tools, prefix, run and evidence}"
source "$W/kit/commands/env.sh"
P="$W/run/Tower VSync"
tag=${1:-live}
mkdir "$E/$tag"; cd "$E/$tag"
launcher="Z:${P//\//\\}\\Open Shader.cmd"
env | rg '^(SDL_|GFXRECON_|VK_|DISPLAY=|XAUTHORITY=|WINE)' > host.env
export VK_LAYER_PATH="$T/usr/share/vulkan/explicit_layer.d"
client=(env VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_CAPTURE_FILE_FLUSH=true GFXRECON_CAPTURE_FILE="$PWD/window.gfxr" SDL_EVENT_LOGGING=2 WINEDEBUG=fixme-all,+debugstr)
envcmd=("${client[@]}" "$WINELOADER" cmd /d /c call "$launcher" --frames 9000)
printf 'timeout -k 2 115 '; printf '%q ' "${envcmd[@]}"; echo
timeout -k 2 115 "${envcmd[@]}" >game.log 2>stderr.log & job=$!
xjob=
cleanup() {
    if kill -0 "$job" 2>/dev/null; then "$WINESERVER" -k; wait "$job" || echo "cleanup rc=$?" >&2; fi
    if [[ -n $xjob ]]; then kill "$xjob" 2>/dev/null || :; wait "$xjob" || :; fi
}
trap cleanup EXIT
for i in {1..1400}; do rg -q 'first frame presented' game.log && break; kill -0 "$job"; sleep .05; done
rg -q 'first frame presented' game.log
id=$(xdotool search --onlyvisible --name '^Tower Vulkan Window$')
[[ $id =~ ^[0-9]+$ ]]
pid=$(xprop -id "$id" _NET_WM_PID | awk '{print $NF}')
echo "timeout=$job x11=$id linux_game_pid=$pid shell=$$" > processes
ps -eo pid,ppid,comm | rg 'X(tiger)?vnc|openbox|wine|tower_vulkan|\.exe|PID' >> processes
rg -i 'tower_vulkan_window.exe|SDL3.dll|vulkan|nvidia|winex11|gfxreconstruct' "/proc/$pid/maps" > modules.maps
xev -id "$id" -event structure > xevents.log 2>&1 & xjob=$!
echo "xev=$xjob" >> processes
mark() { printf '%s %s %s\n' "$1" "$(date +%s%N)" "$(stat -c%s window.gfxr)" >> marks; }
probe() {
    "$WINELOADER" "$E/window_probe.exe" "$1" | tr -d '\r'
}
snapshot() {
    local phase=$1
    mark "$phase"
    probe query > "$phase.win"
    xwininfo -id "$id" > "$phase.geom"
    xprop -id "$id" WM_STATE _NET_WM_STATE _NET_WM_PID _NET_FRAME_EXTENTS > "$phase.prop"
    cat "/proc/$pid/stat" > "$phase.stat"
    rg 'VmRSS|VmHWM|Threads|ctxt_switches' "/proc/$pid/status" > "$phase.status"
}
capture() {
    local phase=$1 x y w h
    snapshot "$phase"
    read -r x y w h < <(awk '/Absolute upper-left [XY]|Width:|Height:/{print $NF}' "$phase.geom" | paste -sd' ')
    rg -q 'IsViewable' "$phase.geom"
    rg -q "iconic=0 x=$x y=$y w=$w h=$h$" "$phase.win"
    xwd -root -silent | xwdtopnm 2>>capture.log | pamcut -left "$x" -top "$y" -width "$w" -height "$h" | pamdepth 255 | pamtopnm > "$W/sample.ppm"
    pnmtopng "$W/sample.ppm" > "$phase.png"
    tail -c "$((w*h*3))" "$W/sample.ppm" > "$W/sample.rgb"
    "$W/kit/oracle/cpu_rgb" "$w" "$h" > "$W/reference.rgb"
    sha256sum < "$W/sample.rgb" >> pixels
    cmp "$W/sample.rgb" "$W/reference.rgb"
}
action() { mark "$1.request"; probe "$2" > "$1.request.win"; mark "$1.posted"; }
wait_iconic() {
    local phase=$1 target=$2
    for i in {1..50}; do
        probe query >> "$phase.poll"
        if tail -1 "$phase.poll" | rg -q "iconic=$target "; then mark "$phase.ack"; return; fi
        sleep .02
    done
    return 1
}
hidden() {
    local phase=$1
    action "$phase" minimize
    wait_iconic "$phase" 1
    sleep .55
    snapshot "$phase.start"
    sleep 2
    snapshot "$phase.end"
}
xdotool windowactivate --sync "$id" windowmove --sync "$id" 126 100 mousemove 4 4
sleep .4
capture initial
mark resize
xdotool windowsize --sync "$id" 511 293
sleep .4
capture resized
mark v
test "$(xdotool getactivewindow)" = "$id"
xdotool key v
sleep .5
capture control
hidden first
action restore restore
wait_iconic restore 0
sleep .4
capture restored
hidden second
action close close
rc=0; wait "$job" || rc=$?; mark exit; echo "$rc" > exit; test "$rc" = 0
