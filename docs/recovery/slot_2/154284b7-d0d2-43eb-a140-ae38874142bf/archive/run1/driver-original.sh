#!/bin/bash
set -euo pipefail
D=${1:?scratch}; E=$D/evidence; r=$E/${2:?run name}; mkdir "$r"
root=$D/root; lib=$root/usr/lib/x86_64-linux-gnu
launcher=$D/public/tower-vulkan-window/open
export XDG_RUNTIME_DIR=$(mktemp -d "$D/wl.XXXXXX")
export PATH="$root/usr/bin:$PATH" LD_LIBRARY_PATH="$lib"
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=2 WLR_LIBINPUT_NO_DEVICES=1
export SDL_VIDEO_DRIVER=wayland LP_NUM_THREADS=1 VK_ICD_FILENAMES="$D/lvp.json"
export OBS_RAW=$(mktemp -d /dev/shm/castle-154284b7.XXXXXX)
echo "$OBS_RAW" > "$r/raw-path"
jq --arg so "$lib/libvulkan_lvp.so" '.ICD.library_path=$so' "$root/usr/share/vulkan/icd.d/lvp_icd.x86_64.json" >"$D/lvp.json"
unset DISPLAY WAYLAND_DISPLAY SWAYSOCK
exec >"$r/driver.log" 2>&1
set -x
LD_PRELOAD="$D/observe.so" WAYLAND_DEBUG=server sway --unsupported-gpu -d -c "$E/sway.config" >"$r/compositor.log" 2>&1 &
swaypid=$!; app=''
cleanup() {
  if [[ -n $app ]] && kill -0 "$app" 2>/dev/null; then kill "$app"; wait "$app" || true; fi
  if kill -0 "$swaypid" 2>/dev/null; then kill -TERM "$swaypid"; fi
  if wait "$swaypid"; then echo 0 >"$r/sway.status"; else echo $? >"$r/sway.status"; fi
}
trap cleanup EXIT
for ((i=0;i<120;i++)); do [[ -S $XDG_RUNTIME_DIR/wayland-1 ]] && break; kill -0 "$swaypid"; sleep .05; done
test -S "$XDG_RUNTIME_DIR/wayland-1"; export WAYLAND_DISPLAY=wayland-1
sockets=("$XDG_RUNTIME_DIR"/sway-ipc*.sock); export SWAYSOCK=${sockets[0]}
swaymsg -r 'focus output HEADLESS-1' | jq -e 'all(.[]; .success)'
"$launcher" --list-display-modes > "$r/offers.txt"
cmp "$r/offers.txt" "$D/prior/run/offers.txt"
swaymsg -r -t get_outputs > "$r/before.outputs.json"
jq -e 'any(.[]; .name=="HEADLESS-1" and .focused)' "$r/before.outputs.json"
for n in 1 2; do rg -q "^OBS CAPTURE HEADLESS-$n " "$r/compositor.log"; done
WAYLAND_DEBUG=client stdbuf -oL "$launcher" --display 1 --exclusive 1600 900 60000 1000 --adapter 0 --frames 36 >"$r/game.log" 2>"$r/client.log" &
app=$!
for ((i=0;i<400;i++)); do rg -qx 'first frame presented' "$r/game.log" && break; kill -0 "$app"; sleep .005; done
rg -qx 'first frame presented' "$r/game.log"
sha256sum "/proc/$app/exe" >"$r/live.sha256"
rg 'libSDL3|libvulkan_lvp' "/proc/$app/maps" >"$r/libs"
swaymsg -r -t get_tree > "$r/steady.tree.json"
wait "$app"; app=''; echo 0 >"$r/game.status"
sleep .1
swaymsg -r -t get_outputs > "$r/after.outputs.json"
swaymsg -r exit
