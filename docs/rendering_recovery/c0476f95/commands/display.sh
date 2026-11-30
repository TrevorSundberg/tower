#!/bin/bash
set -euo pipefail
cd "$W"
source out/commands/env.sh
test ! -e "/tmp/.X11-unix/X${DISPLAY#:}"
umask 077
touch "$XAUTHORITY"
xauth -f "$XAUTHORITY" add "$DISPLAY" . "$(mcookie)"
Xtigervnc "$DISPLAY" -auth "$XAUTHORITY" -nolisten tcp -geometry 1280x800 -depth 24 -rfbport -1 -SecurityTypes None >out/xserver.log 2>&1 & x=$!
trap 'kill "$x"; wait "$x" || :' EXIT
for i in {1..50}; do xdpyinfo >/dev/null 2>&1 && break; sleep .1; done
xdpyinfo >/dev/null
openbox >out/wm.log 2>&1 & wm=$!
echo "X=$x openbox=$wm" >out/display.pids
wait "$wm"
