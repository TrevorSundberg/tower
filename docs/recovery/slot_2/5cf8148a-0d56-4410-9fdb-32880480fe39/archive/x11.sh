#!/bin/bash
set -euxo pipefail
. build/startup_display/env.sh
export DISPLAY=:184 XAUTHORITY="$d/xauth" SDL_VIDEO_DRIVER=x11 VK_ICD_FILENAMES="/etc/vulkan/icd.d/nvidia_icd.json:$d/lvp.json"
xrandr --current >"$ev/x11-before.txt"
for adapter in 0 1; do
    label=x11-adapter-$adapter
    timeout 12 "$d/game" --exclusive 1280 800 61440000 1024000 --display 1 --adapter "$adapter" --frames 120 > "$ev/$label.log" 2>&1 &
    app=$!
    for ((i=0; i<250; i++)); do
        if grep -qx 'first frame presented' "$ev/$label.log"; then break; fi
        sleep .02
    done
    grep -qx 'first frame presented' "$ev/$label.log"
    xrandr --current >"$ev/$label-during.txt"
    xwd -silent -root | xwdtopnm | pnmtopng >"$ev/$label.png"
    for xy in '640 400' '160 100'; do read -r x y <<< "$xy"; pngtopam "$ev/$label.png" | pamcut "$x" "$y" 1 1 | pamtopnm -plain |tail -1 |xargs; done >"$ev/$label.rgb"
    grep -qx '255 255 255' "$ev/$label.rgb"
    grep -Ex '32 159 191|223 96 32' "$ev/$label.rgb"
    wait "$app"
    rg -x 'presented_frames=120' "$ev/$label.log"
    xrandr --current >"$ev/$label-after.txt"; cmp "$ev/x11-before.txt" "$ev/$label-after.txt"
done
rc=0
"$d/game" --display 1 --exclusive 800 600 0 0 --frames 1 > "$ev/x11-timing-refusal.log" || rc=$?
test "$rc" = 1; rg 'desktop restoration unavailable' "$ev/x11-timing-refusal.log"
rc=0
"$d/game" --display 1 --desktop --adapter 20 --frames 1 > "$ev/x11-bad-adapter.log" || rc=$?
test "$rc" = 1
xrandr --current >"$ev/x11-after-errors.txt"; cmp "$ev/x11-before.txt" "$ev/x11-after-errors.txt"
