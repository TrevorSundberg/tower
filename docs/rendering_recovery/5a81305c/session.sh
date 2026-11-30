#!/bin/bash
set -euo pipefail
D=$PWD/.work; E=$D/evidence; d=$(mktemp -d /tmp/tower-wl.XXXXXX); r=$E/${1:?session}
mkdir "$r"
export XDG_RUNTIME_DIR=$d
export PATH="$D/root/usr/bin:$PATH" LD_LIBRARY_PATH="$D/public/tower-vulkan-window/lib:$D/root/usr/lib/x86_64-linux-gnu"
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=2 WLR_LIBINPUT_NO_DEVICES=1
export VK_ICD_FILENAMES="$D/lvp.json" SDL_VIDEO_DRIVER=wayland LP_NUM_THREADS=1
unset DISPLAY WAYLAND_DISPLAY SWAYSOCK
sway --unsupported-gpu -d -c "$E/sway.config" > "$r/sway.log" 2>&1 &
p=$!
cleanup() { kill -TERM "$p"; wait "$p"; rmdir "$d"; }
trap cleanup EXIT
for ((i=0;i<120;i++)); do [[ -S $d/wayland-1 ]] && break; kill -0 "$p"; sleep .05; done
test -S "$d/wayland-1"; export WAYLAND_DISPLAY=wayland-1
sockets=("$d"/sway-ipc*.sock); export SWAYSOCK=${sockets[0]}
swaymsg -r 'focus output HEADLESS-1' | jq -e 'all(.[];.success)'
shift
"$@"
