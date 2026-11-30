#!/usr/bin/env bash
set -euxo pipefail
. .work/paths
cd /
run() {
    local name=$1; shift
    local log="$E/$name.log"
    stdbuf -oL "$L/after" "$@" >"$log" 2>&1 &
    pid=$!
    trap 'kill "$pid" 2>/dev/null || :; wait "$pid" || :' EXIT
    waitline 'first frame presented'
    id=$(xdotool search --onlyvisible --pid "$pid" --name '^Tower Vulkan Window$')
    xdotool getwindowgeometry "$id" > "$E/$name.initial"
    if [[ $name == default ]]; then
        xwd -id "$id" -silent -nobdrs > "$E/default.xwd"
        xdotool windowactivate --sync "$id" key alt+F4
    else
        xdotool windowsize --sync "$id" 511 293
        waitline 'swapchain_height=293'
        sleep .12
        xwd -id "$id" -silent -nobdrs > "$E/orange.xwd"
        waitline 'presented_push_color=5941784'
        sleep .12
        xwd -id "$id" -silent -nobdrs > "$E/green.xwd"
        xdotool getwindowgeometry "$id" > "$E/windowed.geometry"
        xdotool windowactivate --sync "$id" key alt+Return
        waitline 'swapchain_width=1440'
        xdotool getwindowgeometry "$id" > "$E/fullscreen.geometry"
        xdotool key alt+Return
        for ((i=0;i<100;i++)); do
            if [[ $(grep -cx 'swapchain_height=293' "$log") == 2 ]]; then break; fi
            sleep .03
        done
        [[ $(grep -cx 'swapchain_height=293' "$log") == 2 ]]
        xdotool getwindowgeometry "$id" > "$E/restored.geometry"
        cmp "$E/windowed.geometry" "$E/restored.geometry"
        xdotool key v
        waitline 'present_mode=0'
        xdotool key v
        waitline 'present_mode=2'
    fi
    wait "$pid"; trap - EXIT
}
waitline() {
    for ((i=0;i<200;i++)); do
        if grep -Fxq "$1" "$log"; then return; fi
        kill -0 "$pid"; sleep .04
    done
    return 1
}
run default
run push --frames 260 --push-colors 2643169 5941784
grep -Fx presented_frames=260 "$E/push.log"
# Repeat the prior producer's XWD v7 mask, stride and ramp checks.
for name in default orange green; do
    w=511; h=293
    if [[ $name == default ]]; then w=720; h=450; fi
    bash "$E/direct-png.sh" "$E/$name.xwd" "$w" "$h" > "$E/$name.png"
    pngtopnm "$E/$name.png" | pamdepth 255 | pamtopnm | tail -c "$((w*h*3))" > "$E/$name.rgb"
done
cmp "$E/default.rgb" "$W/old/720x450.cpu.rgb"
cmp "$E/orange.rgb" "$WIN/pixels/push.resized-orange.rgb"
cmp "$E/green.rgb" "$WIN/pixels/push.resized-green.rgb"
