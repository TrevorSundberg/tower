#!/bin/bash
set -euo pipefail
D=$PWD/.work; r=$D/evidence/cases; g=$D/candidate/tower-vulkan-window/open
refuse() {
    local label=$1 expected=$2 status=0; shift 2
    WAYLAND_DEBUG=client "$@" >"$r/$label.log" 2>"$r/$label.client" || status=$?
    echo "$status" >"$r/$label.status"; test "$status" = 1
    rg -x "$expected" "$r/$label.log"
    if rg -q 'first frame presented|presented_frames=' "$r/$label.log"; then return 1; fi
}
refuse wrong1 'window manager did not grant requested display' "$D/build/redirect" --display 1 --exclusive 800 600 60000 1000 --frames 6
refuse wrong2 'window manager did not grant requested display' "$D/build/redirect" --display 2 --exclusive 800 600 60000 1000 --frames 6
refuse missing 'requested display ID unavailable' "$g" --display 4294967295 --exclusive 1600 900 60000 1000 --frames 6
refuse unavailable 'requested exclusive resolution and refresh unavailable' "$g" --display 1 --exclusive 1600 900 60000 1001 --frames 6
for mode in window desktop exclusive; do
  args=(); if [[ $mode == desktop ]]; then args=(--desktop); elif [[ $mode == exclusive ]]; then args=(--exclusive 800 600 60000 1000); fi
  "$g" "${args[@]}" --adapter 0 --frames 8 > "$r/$mode.log" 2>&1
  rg -x 'presented_frames=8' "$r/$mode.log"
done
