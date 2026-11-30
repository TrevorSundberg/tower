#!/bin/bash
set -euxo pipefail
. build/startup_display/env.sh
export SWAYSOCK=$(ls "$XDG_RUNTIME_DIR"/sway-ipc*.sock)
outputs() { swaymsg -r -t get_outputs | jq -S '[.[]|{name,active,rect,current_mode,scale,transform}]'; }
run() {
    local name=$1 expected=$2 rc=0; shift 2
    timeout 12 "$@" >"$ev/$name.log" 2>&1 || rc=$?
    echo "$rc" >"$ev/$name.status"; test "$rc" = "$expected"
}
ready() {
    for ((i=0; i<250; i++)); do
        if grep -qx 'first frame presented' "$1"; then return; fi
        sleep .02
    done
    cat "$1"; return 1
}
pixel() { pngtopam "$1" | pamcut "$2" "$3" 1 1 | pamdepth 255 | pamtopnm -plain | tail -1 | xargs; }
check_pixels() {
    local label=$1 w=$2 h=$3 castle bg
    castle=$(pixel "$ev/$label.png" "$((w/2))" "$((h/2))")
    bg=$(pixel "$ev/$label.png" "$((w/8))" "$((h/8))")
    echo "$castle | $bg" > "$ev/$label.rgb"
    test "$castle" = '255 255 255'
    [[ $bg = '32 159 191' || $bg = '223 96 32' ]]
}
grim -s 1 -o HEADLESS-1 "$ev/HEADLESS-1-clean.png"
grim -s 2 -o HEADLESS-2 "$ev/HEADLESS-2-clean.png"
outputs >"$ev/before.json"
"$d/base" --list-display-modes >"$ev/base-scaled-list.txt"
"$d/game" --list-display-modes >"$ev/list.txt"
cmp "$ev/base-scaled-list.txt" "$ev/list.txt"
for id in 1 2; do
    output=HEADLESS-2; other=HEADLESS-1; scale=2; other_scale=1; w=1600; h=1000
    if [[ $id = 2 ]]; then output=HEADLESS-1; other=HEADLESS-2; scale=1; other_scale=2; w=1280; h=800; fi
    for mode in desktop exclusive; do
        swaymsg focus output "$other"
        label=selected-$id-$mode; args=(--desktop)
        if [[ $mode = exclusive ]]; then args=(--exclusive 800 600 60000 1000); fi
        grim -s "$other_scale" -o "$other" "$ev/$label-other-before.png"
        timeout 15 "$d/game" --adapter 0 "${args[@]}" --display "$id" --frames 120 >"$ev/$label.log" 2>&1 &
        app=$!
        ready "$ev/$label.log"
        swaymsg -r -t get_tree >"$ev/$label-tree.json"
        jq -e --arg out "$output" 'any(.. | objects | select(.type=="output" and .name==$out); any(.. | objects; .name=="Tower Vulkan Window" and .fullscreen_mode==1))' "$ev/$label-tree.json"
        grim -s "$scale" -o "$output" "$ev/$label.png"
        grim -s "$other_scale" -o "$other" "$ev/$label-other-during.png"
        cmp "$ev/$label-other-before.png" "$ev/$label-other-during.png"
        outputs >"$ev/$label-during.json"; cmp "$ev/before.json" "$ev/$label-during.json"
        wait "$app"; rg -x "display_id=$id|presented_frames=120" "$ev/$label.log"
        check_pixels "$label" "$w" "$h"
        for ((i=0; i<40; i++)); do
            grim -s "$scale" -o "$output" "$ev/$label-after.png"
            if cmp -s "$ev/$output-clean.png" "$ev/$label-after.png"; then break; fi
            sleep .05
        done
        cmp "$ev/$output-clean.png" "$ev/$label-after.png"
        outputs >"$ev/$label-after.json"; cmp "$ev/before.json" "$ev/$label-after.json"
        swaymsg -r -t get_tree | jq -e 'all(.. | objects; .name!="Tower Vulkan Window")'
    done
done
run missing 1 "$d/game" --exclusive 800 600 60 1 --display 4294967295 --frames 1
rg -x 'requested display ID unavailable' "$ev/missing.log"
# 1600x900 is offered only by ID 1. Never fall back to it from ID 2.
run wrong-offer 1 "$d/game" --display 2 --exclusive 1600 900 60 1 --frames 1
rg -x 'requested exclusive resolution and refresh unavailable' "$ev/wrong-offer.log"
run other-offer 0 "$d/game" --display 1 --exclusive 1600 900 60 1 --frames 5
run redirect 1 "$d/redirect" --display 2 --exclusive 800 600 60 1 --frames 1
rg -x 'test redirecting exclusive request to another display' "$ev/redirect.log"
rg -x 'observed_display_id=1' "$ev/redirect.log"
rg -x 'window manager did not grant requested display' "$ev/redirect.log"
if grep -qx 'first frame presented' "$ev/redirect.log"; then exit 1; fi
for spec in 'windowed --display 2' 'undecorated --undecorated --display 2' 'duplicate --desktop --display 2 --display 2' 'zero --display 0 --desktop' 'overflow --display 4294967296 --desktop' 'negative --desktop --display -1' 'no-value --desktop --display' 'list-with-id --list-display-modes --display 2'; do
    read -ra fields <<<"$spec"; run "usage-${fields[0]}" 2 "$d/game" "${fields[@]:1}"
done
for spec in 'default' 'borderless --undecorated' 'default-desktop --desktop' 'default-exclusive --exclusive 800 600 60 1'; do
    read -ra fields <<<"$spec"
    run "${fields[0]}" 0 "$d/game" "${fields[@]:1}" --frames 6
    rg -x 'presented_frames=6' "$ev/${fields[0]}.log"
done
outputs >"$ev/after-controls.json"; cmp "$ev/before.json" "$ev/after-controls.json"
