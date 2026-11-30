#!/bin/bash
set -euo pipefail
source "${BORDER_ENV:-.task/evidence/commands/env}"
mkdir "$E/guards"; cd "$E/guards"
"$P/open" --adapter 0 --frames 20 >castle.log 2>&1
rg -qx 'presented_frames=20' castle.log
"$P/open_fragment" --desktop --frames 12 >desktop.log 2>&1
rg -qx 'effective_window_mode=2' desktop.log
for tag in exclusive maximized; do
 args=(--exclusive 1280 800 60 1 --present-mode 1000361000)
 [[ $tag != maximized ]] || args=()
 SDL_EVENT_LOGGING=2 stdbuf -oL "$P/open_fragment" "${args[@]}" >"$tag.log" 2>&1 &
 pid=$!
 trap 'if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi; wait "$pid" || true' EXIT
 for i in {1..200}; do rg -qx 'first frame presented' "$tag.log" && break; kill -0 "$pid"; sleep .03; done
 rg -qx 'first frame presented' "$tag.log"
 id=$(xdotool search --pid "$pid" --name '^Tower Vulkan Window$'); xdotool windowactivate --sync "$id"
 if [[ $tag == maximized ]]; then wmctrl -ir "$id" -b add,maximized_vert,maximized_horz; sleep .2; fi
 xdotool key b; sleep .2
 xprop -id "$id" _NET_WM_STATE _NET_FRAME_EXTENTS _MOTIF_WM_HINTS >"$tag.properties"
 if [[ $tag == maximized ]]; then
  rg -q _NET_WM_STATE_MAXIMIZED_VERT "$tag.properties"
  wmctrl -ir "$id" -b remove,maximized_vert,maximized_horz; sleep .2
  xmessage -name 'input-control' -buttons done:0 -timeout 6 'Keyboard focus control' >helper.log 2>&1 & helper=$!
  for i in {1..100}; do helperid=$(xdotool search --onlyvisible --name '^input-control$') && break; sleep .02; done
  xdotool windowactivate --sync "$helperid"
  xdotool getactivewindow >other-focus
  xdotool key b; sleep .15; wmctrl -ic "$helperid"; wait "$helper" || test "$?" -eq 1
  xdotool windowactivate --sync "$id"
  [[ $(rg -c '^effective_window_mode' "$tag.log") == 1 ]]
  xdotool key b; sleep .2; rg -qx 'effective_window_mode=1' "$tag.log"
 else
  [[ $(sed -n 's/^effective_window_mode=//p' "$tag.log") == 3 ]]
  rg -q '_NET_WM_STATE_FULLSCREEN' "$tag.properties"
  xdotool key v; sleep .2; xdotool key alt+Return; sleep .25
  xdotool key b; sleep .2; xdotool key alt+Return; sleep .25
  xdotool key b; xdotool key alt+Return; sleep .25
  [[ $(sed -n 's/^effective_window_mode=//p' "$tag.log"|paste -sd' ') == '3 0 1 3 1' ]]
 fi
 wmctrl -ic "$id"; wait "$pid"; trap - EXIT
done
rc=0; "$P/open_fragment" --present-mode 1 --frames 12 >unavailable.log 2>&1 || rc=$?
echo "$rc" >unavailable.exit; test "$rc" = 1
