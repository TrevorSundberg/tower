#!/bin/bash
set -euo pipefail
source "${BORDER_ENV:-.task/evidence/commands/env}"
[[ ! -e /tmp/.X11-unix/X${DISPLAY#:} ]]
mkdir -p "$R/run"; chmod 700 "$R/run"; cd "$R/run"
touch "$XAUTHORITY"; xauth add "$DISPLAY" . "$(mcookie)"
Xtigervnc "$DISPLAY" -geometry 1280x800 -depth 24 -auth "$XAUTHORITY" -nolisten tcp -rfbport -1 -rfbunixpath "framebuffer.${DISPLAY#:}" -SecurityTypes None >"$E/display.${DISPLAY#:}.log" 2>&1 &
xp=$!
trap 'kill "$xp"; wait "$xp" || true' EXIT
for i in {1..100}; do xdpyinfo >/dev/null 2>&1 && break; sleep .03; done
xdpyinfo >/dev/null
args=(); if [[ ${1:-} == deny ]]; then
 sed '/<applications>/a\  <application class="*"><decor>no</decor></application>' /etc/xdg/openbox/rc.xml >deny.xml
 sed -i 's|<keepBorder>yes</keepBorder>|<keepBorder>no</keepBorder>|' deny.xml
 args=(--config-file "$PWD/deny.xml")
fi
openbox --sm-disable "${args[@]}" >"$E/wm.${DISPLAY#:}.log" 2>&1 &
op=$!
trap 'kill "$op" "$xp"; wait "$op" || true; wait "$xp" || true' EXIT
for i in {1..100}; do wmctrl -m >/dev/null 2>&1 && break; sleep .04; done
wmctrl -m; xset r rate 220 22
while [[ ! -e "$R/run/stop.${DISPLAY#:}" ]]; do sleep .2; done
