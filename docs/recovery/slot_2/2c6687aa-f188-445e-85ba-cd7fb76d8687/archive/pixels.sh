#!/usr/bin/env bash
set -euxo pipefail
. build/list_display_modes/env.sh
for driver in x11 wayland; do
    export SDL_VIDEO_DRIVER=$driver
    if test "$driver" = x11; then args=(1280 800 61440000 1024000); else args=(800 600 60000 1000); fi
    timeout 20 "$d/tower_vulkan_window" --exclusive "${args[@]}" --frames 160 > "$ev/$driver-pixel-run.txt" 2>&1 &
    app=$!
    for ((i=0; i<120; i++)); do
        if grep -qx 'first frame presented' "$ev/$driver-pixel-run.txt"; then break; fi
        sleep 0.025
    done
    grep -qx 'first frame presented' "$ev/$driver-pixel-run.txt"
    if test "$driver" = x11; then
        "$deps/usr/bin/gm" import -silent -window root "$ev/x11.png"
    else
        (exec 9<"$d/xdg"; cd "$ev"; export XDG_RUNTIME_DIR=/proc/self/fd/9; "$deps/usr/bin/weston-screenshooter")
        mv "$ev"/wayland-screenshot-*.png "$ev/wayland.png"
    fi
    wait "$app"
    grep -x 'presented_frames=160' "$ev/$driver-pixel-run.txt"
    "$deps/usr/bin/gm" identify "$ev/$driver.png"
    "$deps/usr/bin/gm" convert "$ev/$driver.png" -crop 1x1+640+400 +repage -depth 8 rgb:- | od -An -tu1 > "$ev/$driver-castle.rgb"
    "$deps/usr/bin/gm" convert "$ev/$driver.png" -crop 1x1+250+100 +repage -depth 8 rgb:- | od -An -tu1 > "$ev/$driver-bg.rgb"
    grep -Ex ' *255 +255 +255' "$ev/$driver-castle.rgb"
    grep -Ex ' *32 +159 +191| *223 +96 +32' "$ev/$driver-bg.rgb"
done
xrandr --current > "$ev/x11-after-pixels.current"
cmp "$ev/x11-before.current" "$ev/x11-after-pixels.current"
"$deps/usr/bin/wayland-info" > "$ev/wl-after-pixels.info"
diff -u <(grep -A7 "interface: 'wl_output'" "$ev/wl-before.info") <(grep -A7 "interface: 'wl_output'" "$ev/wl-after-pixels.info")
