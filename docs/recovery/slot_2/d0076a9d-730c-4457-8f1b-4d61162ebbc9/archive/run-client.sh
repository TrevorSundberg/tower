#!/bin/bash
set -euo pipefail
. /tmp/vertex-wl-d0076a9d/evidence/env-client.sh
export VK_ICD_FILENAMES="$d/evidence/lvp.json"
e="$d/evidence"
pkg="$d/relocated build/tower-vertex-color"
cd "$d/unrelated"
exec >"$e/driver.log" 2>&1
set -x
pwd
swaymsg -r -t get_version
grim -o HEADLESS-1 "$e/before.png"
WAYLAND_DEBUG=client stdbuf -oL "$pkg/open" --three-quarter >"$e/game.log" 2>"$e/protocol.log" &
app=$!
cleanup() {
    if [[ -n $app ]] && kill -0 "$app" 2>/dev/null; then kill "$app"; fi
    if [[ -n $app ]]; then wait "$app" && echo 0 >"$e/app.status" || echo $? >"$e/app.status"; fi
}
trap cleanup EXIT
receipt() {
    for ((i=0;i<100;i++)); do
        if grep -qx "$1" "$e/game.log"; then return 0; fi
        kill -0 "$app"
        sleep .05
    done
    echo "Timed out waiting for $1"; return 1
}
receipt 'presented_edited_value=0'
readlink -f "/proc/$app/exe" "/proc/$app/cwd" > "$e/live-paths.log"
tr '\0' ' ' < "/proc/$app/cmdline" > "$e/live-args.log"
rg 'libSDL3|libvulkan|wayland-client' "/proc/$app/maps" > "$e/live-maps.log"
sha256sum "/proc/$app/exe" "$pkg/lib/libSDL3.so.0" "$pkg/perspective_vertex.spv" "$pkg/three_quarter_fragment.spv" > "$e/live-hashes.log"
swaymsg -r -t get_tree > "$e/first.tree.json"
id=$(jq -er --argjson pid "$app" '..|objects|select(.pid?==$pid and .shell=="xdg_shell")|.id' "$e/first.tree.json")
for state in original edited resized; do
    if [[ $state == edited ]]; then wtype -s 300 -P c -s 120 -p c -s 180; receipt 'presented_edited_value=1'; fi
    if [[ $state == resized ]]; then
        swaymsg -r "[con_id=$id] resize set width 192 px height 96 px" | jq -e 'all(.[];.success)'
        receipt 'presented_vertex_width=192'
    fi
    sleep .15
    swaymsg -r -t get_tree > "$e/$state.tree.json"
    jq -e --argjson pid "$app" --argjson id "$id" '..|objects|select(.pid?==$pid and .id==$id and .focused and .shell=="xdg_shell")|{pid,id,name,shell,rect,window_rect,geometry,focused}' "$e/$state.tree.json" > "$e/$state.client.json"
    read -r x y w h < <(jq -r '[.rect.x+.window_rect.x,.rect.y+.window_rect.y,.window_rect.width,.window_rect.height]|@tsv' "$e/$state.client.json")
    if [[ $state == resized ]]; then [[ $w == 192 && $h == 96 ]]; else [[ $w == 64 && $h == 32 ]]; fi
    grim -o HEADLESS-1 "$e/$state-output.png"
    pngtopnm "$e/$state-output.png" | pamcut -left "$x" -top "$y" -width "$w" -height "$h" | pamtopnm > "$e/$state.ppm"
    tail -c "$((w*h*3))" "$e/$state.ppm" | "$d/receipt/final-three-quarter/fixture" "$state" --three-quarter > "$e/$state.oracle"
    if cmp "$e/$state.ppm" "$d/receipt/final-three-quarter/$state.ppm" > "$e/$state.cmp"; then echo identical >> "$e/$state.cmp"; else echo differs >> "$e/$state.cmp"; fi
done
swaymsg -r "[con_id=$id] kill" | jq -e 'all(.[];.success)'
for ((i=0;i<100;i++)); do if ! kill -0 "$app" 2>/dev/null; then break; fi; sleep .05; done
if kill -0 "$app" 2>/dev/null; then echo 'Close timed out'; exit 1; fi
wait "$app"; echo 0 > "$e/app.status"; app=''
swaymsg -r -t get_tree > "$e/closed.tree.json"
jq -e --argjson id "$id" '[..|objects|select(.id?==$id)]|length==0' "$e/closed.tree.json"
grim -o HEADLESS-1 "$e/closed.png"
cmp "$e/before.png" "$e/closed.png"
