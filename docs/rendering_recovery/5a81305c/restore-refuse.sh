#!/bin/bash
set -euo pipefail
D=${1:?scratch root}; E=$D/evidence; run=$E/run; mkdir "$run"
root=$D/root; lib=$root/usr/lib/x86_64-linux-gnu; launcher=$D/candidate/tower-vulkan-window/open
export XDG_RUNTIME_DIR=$(mktemp -d /tmp/tower-wl.XXXXXX)
export PATH="$root/usr/bin:$PATH" LD_LIBRARY_PATH="$lib"
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=2 WLR_LIBINPUT_NO_DEVICES=1
export SDL_VIDEO_DRIVER=wayland LP_NUM_THREADS=1 VK_ICD_FILENAMES="$D/lvp.json"
jq --arg so "$lib/libvulkan_lvp.so" '.ICD.library_path=$so' "$root/usr/share/vulkan/icd.d/lvp_icd.x86_64.json" >"$D/lvp.json"
unset DISPLAY WAYLAND_DISPLAY SWAYSOCK
exec >"$run/driver.log" 2>&1
set -x
sway --unsupported-gpu -d -c "$E/sway.config" >"$run/sway.log" 2>&1 &
compositor=$!; app=''
cleanup() {
  if [[ -n $app ]]; then kill "$app" 2>/dev/null || :; wait "$app" || :; fi
  if kill -0 "$compositor" 2>/dev/null; then kill -TERM "$compositor"; fi
  if wait "$compositor"; then echo 0 >"$run/sway.status"; else echo "$?" >"$run/sway.status"; fi
}
trap cleanup EXIT
for ((i=0;i<120;i++)); do [[ -S $XDG_RUNTIME_DIR/wayland-1 ]] && break; kill -0 "$compositor"; sleep .05; done
test -S "$XDG_RUNTIME_DIR/wayland-1"
export WAYLAND_DISPLAY=wayland-1
sockets=("$XDG_RUNTIME_DIR"/sway-ipc*.sock); export SWAYSOCK=${sockets[0]}
cmd() { swaymsg -r "$*" | jq -e 'all(.[]; .success)'; }
capture() {
    local p=$1
    sleep .35
    swaymsg -r -t get_outputs >"$run/$p.outputs.json"
    swaymsg -r -t get_tree >"$run/$p.tree.json"
    grim -s 1 -o HEADLESS-1 "$run/$p.1.png"; grim -s 2 -o HEADLESS-2 "$run/$p.2.png"
    jq '[..|objects|select(.type?=="output")|.name as $out|..|objects|select(.name?=="Tower Vulkan Window")|{output:$out,id,pid,focused,fullscreen_mode,rect,window_rect,deco_rect}]' "$run/$p.tree.json" >"$run/$p.client.json"
    if [[ -f $run/game.log ]]; then wc -l "$run"/{game.log,wayland.log} >"$run/$p.offsets"; fi
}
key() { wtype -s 70 -M alt -s 80 -P Return -s 80 -p Return -s 80 -m alt -s 80; }
cmd focus output HEADLESS-1
capture before
"$launcher" --list-display-modes > "$run/offers.txt"
# Map IDs by each output's unique current logical extent, check exact tuple is secondary-only.
secondary=$(awk -F= '/^display_id=/{id=$2} /^current 800 500 /{print id}' "$run/offers.txt")
primary=$(awk -F= '/^display_id=/{id=$2} /^current 1280 800 /{print id}' "$run/offers.txt")
test -n "$primary"; test -n "$secondary"; test "$primary" != "$secondary"
test "$(awk -F= '/^display_id=/{id=$2} /^--exclusive 1600 900 60000 1000$/{print id}' "$run/offers.txt")" = "$secondary"
WAYLAND_DEBUG=client stdbuf -oL "$launcher" --display "$secondary" --exclusive 1600 900 60000 1000 --adapter 0 --frames 1800 >"$run/game.log" 2>"$run/wayland.log" &
app=$!
for ((i=0;i<220;i++)); do rg -qx 'first frame presented' "$run/game.log" && break; kill -0 "$app"; sleep .05; done
rg -qx 'first frame presented' "$run/game.log"
sha256sum "/proc/$app/exe" >"$run/live-exe.sha256"
rg 'libSDL3|libvulkan_lvp' "/proc/$app/maps" >"$run/libraries.txt"
capture startup
id=$(jq -er '.[0]|select(.output=="HEADLESS-2" and .fullscreen_mode==1)|.id' "$run/startup.client.json")
cmd "[con_id=$id] focus"; key
capture first-float
jq -e 'length==1 and .[0].fullscreen_mode==0 and .[0].output=="HEADLESS-2"' "$run/first-float.client.json"
cmd "[con_id=$id] move container to output HEADLESS-1"; cmd "[con_id=$id] focus"
capture moved
jq -e 'length==1 and .[0].fullscreen_mode==0 and .[0].output=="HEADLESS-1" and .[0].focused' "$run/moved.client.json"
key
for ((i=0;i<40;i++)); do kill -0 "$app" 2>/dev/null || break; sleep .05; done
if kill -0 "$app" 2>/dev/null; then capture continuing; echo 'game continued after re-entry' >&2; exit 3; fi
if wait "$app"; then status=0; else status=$?; fi
app=''; echo "$status" >"$run/game.status"; capture after
test "$status" = 1
rg -x 'requested exclusive resolution and refresh unavailable' "$run/game.log"
