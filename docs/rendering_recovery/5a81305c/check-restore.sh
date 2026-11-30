#!/bin/bash
set -euo pipefail
D=${1:?scratch root}; E=$D/evidence; r=$E/run; c=$D/control/control
export PATH="$D/root/usr/bin:$PATH" LD_LIBRARY_PATH="$D/root/usr/lib/x86_64-linux-gnu"
scratch=$(mktemp -d "$D/verify.XXXXXX")
trap 'rm -r "$scratch"' EXIT
check_layout() { jq -Sc '[.[]|{name,rect,current_mode,scale,transform,active,current_workspace}]|sort_by(.name)' "$1"; }
test "$(cat "$r/game.status")" = 1
test "$(cat "$r/sway.status")" = 0
test "$(tail -1 "$r/game.log")" = 'requested exclusive resolution and refresh unavailable'
cmp "$r/offers.txt" "$c/modes.txt"
cmp "$r/before.outputs.json" "$r/after.outputs.json"
for p in startup first-float moved; do
    cmp <(check_layout "$r/before.outputs.json") <(check_layout "$r/$p.outputs.json")
done
for n in 1 2; do
    cmp "$r/before.$n.png" "$r/after.$n.png"
    cmp "$c/before.$n.png" "$c/after.$n.png"
done
cmp "$r/before.1.png" "$r/startup.1.png"
cmp "$r/before.1.png" "$r/first-float.1.png"
cmp "$r/before.2.png" "$r/moved.2.png"
jq -e 'length==0' "$r/after.client.json" >/dev/null
echo 'Both output states and both clean desktops restored exactly. Other desktop unchanged at every settled game capture.'
for p in startup first-float moved; do
    n=2; [[ $p != moved ]] || n=1
    read -r ox oy scale < <(jq -r --arg name "HEADLESS-$n" '.[]|select(.name==$name)|[.rect.x,.rect.y,.scale]|@tsv' "$r/$p.outputs.json")
    read -r x y w h < <(jq -r '.[0]|[(.rect.x+.window_rect.x),(.rect.y+.window_rect.y),.window_rect.width,.window_rect.height]|@tsv' "$r/$p.client.json")
    cw=$((w*scale)); ch=$((h*scale))
    pngtopnm "$r/$p.$n.png" | pamcut "$(((x-ox)*scale))" "$(((y-oy)*scale))" "$cw" "$ch" >"$scratch/client"
    ppmhist "$scratch/client" >"$r/$p.hist"
    rg -q 'Summary: 2 colors' "$r/$p.hist"
    rg -q '^ *255 +255 +255\s' "$r/$p.hist"
    rg -q '^ *(32 +159 +191|223 +96 +32)\s' "$r/$p.hist"
    if [[ $p == startup ]]; then dw=1600; dh=900; else dw=$cw; dh=$ch; fi
    tile=$((dh/15)); if ((dw/11 < tile)); then tile=$((dw/11)); fi
    # Sample the centers of all 63 castle tiles after Wayland viewport scaling.
    left=$(((dw-7*tile)/2)); top=$(((dh-9*tile)/2))
    { echo P1; echo "7 9"; for ((y=0;y<9;y++)); do for ((x=0;x<7;x++)); do
        px=$(((left+x*tile+tile/2)*cw/dw)); py=$(((top+y*tile+tile/2)*ch/dh));
        pamcut "$px" "$py" 1 1 "$scratch/client" | ppmcolormask "#ffffff" | pnmtoplainpnm | tail -1 | tr -d "\n";
    done; echo; done; } >"$scratch/observed"
    pnmtoplainpnm "$D/control/source/castle.pbm" >"$scratch/expected"
    cmp "$scratch/expected" "$scratch/observed"
    echo "$p HEADLESS-$n: client ${dw}x${dh} drawable. Castle mask centers and two-color capture matched."
done
test "$(rg -c 'xdg_toplevel@.*\.set_fullscreen\(' "$r/wayland.log")" = 1
test "$(rg -c 'xdg_toplevel@.*\.unset_fullscreen\(' "$r/wayland.log")" = 1
test "$(rg -c 'wl_keyboard@.*\.key\([^)]*, 1\)' "$r/wayland.log")" = 2
keyline=$(rg -n 'wl_keyboard@.*\.key\([^)]*, 1\)' "$r/wayland.log" | tail -1 | cut -d: -f1)
tail -n+"$keyline" "$r/wayland.log" >"$r/refusal-tail.log"
rg 'wl_surface@.*\.attach\(nil' "$r/refusal-tail.log"
rg 'xdg_toplevel@.*\.destroy' "$r/refusal-tail.log"
if rg '\.set_fullscreen\(|\.attach\(wl_buffer@|wl_surface@.*\.frame\(' "$r/refusal-tail.log"; then exit 1; fi
echo 'Second key down through exit: zero fullscreen requests, frame requests or non-null attachments.'
for f in "$r/wayland.log"; do
    rg -n 'wl_output@.*\.name\("HEADLESS|\.set_fullscreen\(|\.unset_fullscreen\(|\.enter\(wl_output|\.leave\(wl_output|wl_keyboard@.*\.(key|modifiers)\(' "$f" >"${f%wayland.log}transitions.txt"
done
test "$(rg -c 'xdg_toplevel@.*\.set_fullscreen\(' "$c/wayland.log")" = 2
rg -x 'reentered HEADLESS-1 .* drawable=800x600 swapchain=800x600' "$c/check.log"
