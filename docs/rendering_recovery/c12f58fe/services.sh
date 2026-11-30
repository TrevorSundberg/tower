#!/bin/bash
set -eu
source env.sh
case "$1" in
server) exec python3 -u -m http.server 18376 --bind 127.0.0.1 --directory site/webgpu;;
x) touch "$XAUTHORITY"; xauth -f "$XAUTHORITY" add :123 . "$(mcookie)"; exec Xtigervnc :123 -geometry 1600x1000 -depth 24 -rfbport -1 -nolisten tcp -auth "$XAUTHORITY";;
wm) export DISPLAY=:123; exec openbox --sm-disable;;
way) unset DISPLAY; m="$d/modern/sys"; l="$m/usr/lib/x86_64-linux-gnu"; export XDG_DATA_DIRS="$m/usr/share:$XDG_DATA_DIRS" WLR_RENDERER="$2" WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=2 WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD129; exec "$l/ld-linux-x86-64.so.2" --library-path "$l:$LD_LIBRARY_PATH" "$m/usr/bin/sway" --unsupported-gpu -d -c "$d/prev/sway.conf";;
esac
