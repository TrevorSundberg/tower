#!/bin/bash
set -euo pipefail
D=$PWD/.work; E=$D/evidence; game=$D/candidate/tower-vulkan-window/open
export SWAYSOCK=$(ls "$XDG_RUNTIME_DIR"/sway-ipc*.sock)
mode=$1; run=$E/${2:-$mode}; mkdir "$run"
exec > >(tee "$run/driver.log") 2>&1
set -x
app=''
cleanup() { if [[ -n $app ]]; then kill "$app" 2>/dev/null || :; wait "$app" || :; fi; }
trap cleanup EXIT
cmd() { swaymsg -r "$*" | jq -e 'all(.[]; .success)'; }
snapshot() {
    local label=$1
    sleep .23
    swaymsg -r -t get_outputs >"$run/$label.outputs.json"
    swaymsg -r -t get_tree >"$run/$label.tree.json"
    grim -s 1 -o HEADLESS-1 "$run/$label.1.png"
    grim -s 2 -o HEADLESS-2 "$run/$label.2.png"
    jq '[..|objects|select(.type?=="output")| .name as $output | ..|objects|select(.name?=="Tower Vulkan Window")|{output:$output,id,pid,focused,fullscreen_mode,rect,window_rect,deco_rect,border}]' "$run/$label.tree.json" | tee "$run/$label.client.json"
    if [[ -n $app ]]; then wc -l "$run"/{game.log,wayland.log} >"$run/$label.offsets"; fi
}
key() {
    wtype -s 70 -M alt -s 80 -P Return -s 80 -p Return -s 80 -m alt -s 80
}
cmd focus output HEADLESS-1
snapshot before
args=(--desktop)
if [[ $mode = exclusive ]]; then args=(--exclusive 800 600 60000 1000); fi
WAYLAND_DEBUG=client stdbuf -oL "$game" --adapter 0 --display 1 "${args[@]}" --frames 1800 >"$run/game.log" 2>"$run/wayland.log" &
app=$!
for ((i=0;i<250;i++)); do
    if rg -qx 'first frame presented' "$run/game.log"; then break; fi
    kill -0 "$app"; sleep .03
done
rg -qx 'first frame presented' "$run/game.log"
rg 'libSDL3|libvulkan_lvp' "/proc/$app/maps" >"$run/libraries.txt"
snapshot startup
id=$(jq -er '.[0]|select(.output=="HEADLESS-2" and .fullscreen_mode==1)|.id' "$run/startup.client.json")
cmd "[con_id=$id] focus"
key
snapshot first-float
jq -e 'length==1 and .[0].fullscreen_mode==0' "$run/first-float.client.json"
# If Sway returned the floating client to the selected output, move it as a user could.
if [[ $(jq -r '.[0].output' "$run/first-float.client.json") == HEADLESS-2 ]]; then
    cmd "[con_id=$id] move container to output HEADLESS-1"
    cmd "[con_id=$id] focus"
    snapshot moved
fi
cmd "[con_id=$id] resize set width 511 px height 293 px"
snapshot resized
key
snapshot reentered
key
snapshot returned
cmd "[con_id=$id] kill"
wait "$app"; app=''
snapshot after
