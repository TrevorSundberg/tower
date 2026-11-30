#!/bin/bash
set -euxo pipefail
. build/startup_display/env.sh
export SWAYSOCK=$(ls "$XDG_RUNTIME_DIR"/sway-ipc*.sock)
for i in $(seq 1 12); do
    id=$((i%2+1)); focus=HEADLESS-1; mode=(--desktop); present=2
    if ((id==2)); then focus=HEADLESS-2; fi
    if ((i%4>=2)); then mode=(--exclusive 800 600 60 1); fi
    if ((i%3==0)); then present=1; fi
    swaymsg focus output "$focus"
    timeout 8 "$d/game" --display "$id" "${mode[@]}" --present-mode "$present" --frames 2 >"$ev/stress-$i.log" 2>&1
    rg -xq "display_id=$id" "$ev/stress-$i.log"
    rg -xq 'presented_frames=2' "$ev/stress-$i.log"
done
swaymsg -r -t get_tree >"$ev/final-tree.json"
jq -e 'all(..|objects; .name!="Tower Vulkan Window")' "$ev/final-tree.json"
swaymsg -r -t get_outputs |jq -S '[.[]|{name,active,rect,current_mode,scale,transform}]' >"$ev/final-outputs.json"
cmp "$ev/before.json" "$ev/final-outputs.json"
