#!/bin/bash
# Host compositor observation and Netpbm comparison. Run from checkout root.
set -eu -o pipefail
D=$PWD/.work; E=$D/evidence; game=$D/candidate/tower-vulkan-window/open
mode=$1; run=$E/${2:-$mode}
scratch=$(mktemp -d "$D/check.XXXXXX")
trap 'rm -r "$scratch"' EXIT
layout() { jq -Sc '[.[]|{name,rect,current_mode,active,scale,transform}]|sort_by(.name)' "$1"; }
mask() { pngtopnm "$1" | ppmcolormask '#ffffff' | pnmtoplainpnm; }
id=$(jq -er '.[0].id' "$run/startup.client.json")
pid=$(jq -er '.[0].pid' "$run/startup.client.json")
jq -e 'any(.[]; .name=="HEADLESS-1" and .focused)' "$run/before.outputs.json" >/dev/null
for phase in before startup first-float moved resized reentered returned after; do
    cmp <(layout "$run/before.outputs.json") <(layout "$run/$phase.outputs.json")
    if [[ $phase = before || $phase = after ]]; then
        jq -e 'length==0' "$run/$phase.client.json" >/dev/null
        for out in 1 2; do cmp "$run/before.$out.png" "$run/$phase.$out.png"; done
        continue
    fi
    jq -e --argjson id "$id" --argjson pid "$pid" --arg phase "$phase" 'length==1 and (.[0]|.id==$id and .pid==$pid and ($phase=="startup" or .focused))' "$run/$phase.client.json" >/dev/null
    read -r out x y w h fs < <(jq -r '.[0]|[.output,(.rect.x+.window_rect.x),(.rect.y+.window_rect.y),.window_rect.width,.window_rect.height,.fullscreen_mode]|@tsv' "$run/$phase.client.json")
    case "$phase" in startup|first-float) n=2; other=1;; *) n=1; other=2;; esac
    test "$out" = HEADLESS-$n
    cmp "$run/before.$other.png" "$run/$phase.$other.png"
    read -r ox oy s < <(jq -r --arg out "$out" '.[]|select(.name==$out)|[.rect.x,.rect.y,.scale]|@tsv' "$run/$phase.outputs.json")
    cw=$((w*s)); ch=$((h*s))
    pngtopnm "$run/$phase.$n.png" | pamcut "$(((x-ox)*s))" "$(((y-oy)*s))" "$cw" "$ch" >"$scratch/crop"
    ppmhist "$scratch/crop" >"$scratch/hist"
    rg -q 'Summary: 2 colors' "$scratch/hist"
    rg -q '^ *255 +255 +255\s' "$scratch/hist"
    rg -q '^ *(32 +159 +191|223 +96 +32)\s' "$scratch/hist"
    if [[ $phase = startup || $phase = reentered ]]; then
        test "$fs" = 1
        reference=$((3-n))
        mask "$E/positive-reference/exclusive/$phase.$n.png" >"$scratch/want"
        mask "$run/$phase.$n.png" >"$scratch/got"
        cmp "$scratch/want" "$scratch/got"
    else
        test "$fs" = 0
        tile=$((ch/15)); if (( cw/11 < tile )); then tile=$((cw/11)); fi
        px=$((cw-7*tile)); py=$((ch-9*tile))
        pnmenlarge "$tile" "$E/castle.pbm" | pnmpad -white -left=$((px/2)) -right=$((px-px/2)) -top=$((py/2)) -bottom=$((py-py/2)) | pnmtoplainpnm >"$scratch/want"
        ppmcolormask '#ffffff' "$scratch/crop" | pnmtoplainpnm >"$scratch/got"
        cmp "$scratch/want" "$scratch/got"
    fi
    # Compare settled Vulkan extent with latest committed app-surface buffer at the observation.
    read -r lines _ <"$run/$phase.offsets"
    swap=$(head -n "$lines" "$run/game.log" | awk -F= '/^swapchain_width=/{w=$2}/^swapchain_height=/{h=$2}END{print w "x" h}')
    lines=$(awk 'NR==2{print $1}' "$run/$phase.offsets")
    buffer=$(head -n "$lines" "$run/wayland.log" | awk -F '[(), ]+' '/create_buffer\(new id wl_buffer@/{for(i=1;i<=NF;i++) if($i~/^wl_buffer@/) size[$i]=$(i+2) "x" $(i+3)} /wl_surface@.*\.attach\(wl_buffer@/{for(i=1;i<=NF;i++) if($i~/^wl_buffer@/){split($(i-1),a,"."); surface=a[1];pending[surface]=size[$i]}} /wl_surface@.*\.commit\(\)/{for(i=1;i<=NF;i++) if($i~/^wl_surface@/){split($i,a,"."); if(pending[a[1]]!="") last=pending[a[1]]}} END{print last}')
    expected=${cw}x${ch}
    if [[ $mode = exclusive && $fs = 1 ]]; then expected=800x600; fi
    test "$expected" = "$swap"; test "$buffer" = "$swap"
    echo "$phase $out client=$x,$y ${w}x${h} visible=${cw}x${ch} drawable=$buffer swapchain=$swap"
done
cmp "$run/resized.client.json" "$run/returned.client.json"
rg -q 'xdg_toplevel@.*\.close\(' "$run/wayland.log"
test "$(rg -c 'xdg_toplevel@.*\.set_fullscreen\(' "$run/wayland.log")" = 2
test "$(rg -c 'xdg_toplevel@.*\.unset_fullscreen\(' "$run/wayland.log")" = 2
test "$(rg -c 'wl_keyboard@.*\.key\([^,]*, [^,]*, [^,]*, 1\)' "$run/wayland.log")" = 3
echo "PASS $mode, including identical restored geometry, desktop captures and output modes"
