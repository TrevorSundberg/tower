#!/usr/bin/env bash
set -euo pipefail
. build/castle/session.env
unset WAYLAND_DISPLAY
export VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json
cd "$d/Relocated castle"
stdbuf -oL -eL ./open --frames 480 > "$ev/controls.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; wait "$pid" || true' EXIT
for ((i=0;i<300;i++)); do grep -qx 'first frame presented' "$ev/controls.log" && break; sleep .02; done
grep -qx 'first frame presented' "$ev/controls.log"
wid=$(xdotool search --onlyvisible --pid "$pid" --name 'Tower Vulkan Window' | head -1)
test -n "$wid"
xdotool windowactivate --sync "$wid"
for pair in b:1 alt+Return:2 alt+Return:1 b:0; do
    key=${pair%:*}; want=${pair#*:}
    xdotool key "$key"
    for ((i=0;i<120;i++)); do
        if [[ $(grep '^effective_window_mode=' "$ev/controls.log" | tail -1) = "effective_window_mode=$want" ]]; then break; fi
        sleep .025
    done
    test "$(grep '^effective_window_mode=' "$ev/controls.log" | tail -1)" = "effective_window_mode=$want"
    xprop -id "$wid" _NET_WM_STATE _NET_FRAME_EXTENTS >> "$ev/controls-xprop.log"
done
wait "$pid"
trap - EXIT
grep '^effective_window_mode=\|^presented_frames=' "$ev/controls.log"
