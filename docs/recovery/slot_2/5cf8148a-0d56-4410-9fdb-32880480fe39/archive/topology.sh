#!/bin/bash
set -euxo pipefail
. build/startup_display/env.sh
export SWAYSOCK=$(ls "$XDG_RUNTIME_DIR"/sway-ipc*.sock)
swaymsg -r -t get_outputs >"$ev/rebased-single-topology.json"
"$d/game" --list-display-modes >"$ev/rebased-single-list.txt"
rg -x 'display_count=1' "$ev/rebased-single-list.txt"
for mode in desktop exclusive; do
    args=(--desktop)
    if [[ $mode = exclusive ]]; then args=(--exclusive 800 600 60 1); fi
    rc=0; "$d/game" --display 2 "${args[@]}" --frames 1 >"$ev/rebased-disappeared-$mode.log" || rc=$?
    echo "$rc" >"$ev/rebased-disappeared-$mode.status"; test "$rc" = 1
    rg -x 'requested display ID unavailable' "$ev/rebased-disappeared-$mode.log"
done
swaymsg -r -t get_tree |jq -e 'all(..|objects; .name!="Tower Vulkan Window")'
swaymsg create_output
swaymsg output HEADLESS-2 scale 2
swaymsg -r -t get_outputs |jq -S '[.[]|{name,active,rect,current_mode,scale,transform}]' >"$ev/rebased-recreated-two.json"
cmp "$ev/before.json" "$ev/rebased-recreated-two.json"
"$d/game" --list-display-modes > "$ev/rebased-recreated-list.txt"
"$d/game" --display 2 --exclusive 800 600 60 1 --frames 8 > "$ev/rebased-recreated-grant.log"
rg -x 'display_id=2' "$ev/rebased-recreated-grant.log"
rg -x 'presented_frames=8' "$ev/rebased-recreated-grant.log"
