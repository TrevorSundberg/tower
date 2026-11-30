#!/bin/bash
# Arguments: run directory and extracted sample directory. Put Netpbm, jq, GFXReconstruct and rg on PATH.
set -euo pipefail
cmds=$(cd -- "$(dirname -- "$0")" && pwd)
app=$(realpath "$2")
input=$cmds/../input
cd "$1"
tmp=$(mktemp -d)
trap 'rm -r -- "$tmp"' EXIT
gfxrecon-convert window.gfxr --output "$tmp/window.jsonl"
jq -es --argjson shader true -f "$cmds/trace.jq" "$tmp/window.jsonl" >"$tmp/trace.json"
gfxrecon-extract --dir "$tmp/modules" window.gfxr
cmp "$app/triangle.spv" "$tmp/modules/sh8"
cmp "$app/color.spv" "$tmp/modules/sh9"
pid=$(jq -r .pid 01-initial.geometry)
container=$(jq -r .id 01-initial.geometry)
test "$(cat exit)" = 0
jq -e --argjson pid "$pid" '[..|objects|select(.pid?==$pid)]==[]' after.tree >/dev/null
rg -q libVkLayer_khronos_validation.so libs.maps
if rg -i 'VUID-|Validation (Error|Warning)|SYNC-HAZARD' game.log wayland.log; then exit 1; fi
cmp 02-A-resized.geometry 04-A-restored.geometry
cmp 05-B-moved.geometry 07-B-restored.geometry
names=(01-initial 02-A-resized 03-A-full 04-A-restored 05-B-moved 06-B-full 07-B-restored 08-A-returned)
outputs=(1 1 1 1 2 2 2 1)
widths=(720 511 1600 511 511 1280 511 511)
heights=(450 293 1000 293 293 720 293 293)
modes=(0 0 1 0 0 1 0 0)
jq -e --argjson n "${#names[@]}" '(.generations|length)==$n' "$tmp/trace.json" >/dev/null
for i in "${!names[@]}"; do
 tag=${names[i]} o=${outputs[i]} cw=${widths[i]} ch=${heights[i]} f=${modes[i]}
 # Recompute output ancestry and client geometry from the raw compositor snapshot.
 jq -ce --argjson pid "$pid" '.nodes[]|select(.type=="output")|.name as $o|..|objects|select(.pid?==$pid and .shell=="xdg_shell")|{output:$o,id,pid,focused,fullscreen_mode,border,rect,window_rect,deco_rect}' "$tag.tree" | cmp - "$tag.geometry"
 jq -se --arg output "HEADLESS-$o" --argjson id "$container" --argjson w "$cw" --argjson h "$ch" --argjson f "$f" 'length==1 and (.[0]|.id==$id and .output==$output and .focused and .fullscreen_mode==$f and .window_rect.width==$w and .window_rect.height==$h)' "$tag.geometry" >/dev/null
 jq -e 'sort_by(.name)|map([.name,.active,.scale,.rect.x,.rect.y,.rect.width,.rect.height,.current_mode.width,.current_mode.height,.current_mode.refresh])==[["HEADLESS-1",true,1,0,0,1600,1000,1600,1000,60000],["HEADLESS-2",true,1,1600,128,1280,720,1280,720,60000]]' "$tag.outputs" >/dev/null
 read -r ox oy < <(jq -r --arg o "HEADLESS-$o" '.[]|select(.name==$o)|[.rect.x,.rect.y]|@tsv' "$tag.outputs")
 read -r x y < <(jq -r '[.rect.x+.window_rect.x,.rect.y+.window_rect.y]|@tsv' "$tag.geometry")
 for k in 1 2; do
   pngtopnm "$tag.$k.png" >"$tmp/$k.ppm"
   read -r sw sh < <(pamfile -machine "$tmp/$k.ppm" | awk '{print $4,$5}')
   if ((k==1)); then test "$sw $sh" = '1600 1000'; else test "$sw $sh" = '1280 720'; fi
 done
 other=$((3-o))
 pngtopnm "baseline.$other.png" | cmp - "$tmp/$other.ppm"
 pamcut -left "$((x-ox))" -top "$((y-oy))" -width "$cw" -height "$ch" "$tmp/$o.ppm" | pamdepth 255 | pamtopnm >"$tmp/client.ppm"
 tail -c "$((cw*ch*3))" "$tmp/client.ppm" >"$tmp/client.rgb"
 "$input/cpu_rgb" "$cw" "$ch" | cmp - "$tmp/client.rgb"
 hash=$(sha256sum "$tmp/client.rgb"|cut -d' ' -f1)
 if ((cw!=1280)); then awk -v sz="${cw}x${ch}" -v digest="$hash" '$1=="shader" && $3==sz && $5==digest {seen=1} END{exit !seen}' "$input/predecessor-captures.txt"; fi
 head -n "$(cat "$tag.game-lines")" game.log >"$tmp/state"
 for pair in "swapchain_display=$o" "swapchain_width=$cw" "swapchain_height=$ch" "effective_window_mode=$((f*2))"; do test "$(rg "^${pair%=*}=" "$tmp/state" | tail -1)" = "$pair"; done
 jq -e --argjson idx "$i" --argjson w "$cw" --argjson h "$ch" '.generations[$idx].extent=={width:$w,height:$h}' "$tmp/trace.json" >/dev/null
 printf '%s HEADLESS-%s origin=%s,%s %sx%s RGB=%s ' "$tag" "$o" "$x" "$y" "$cw" "$ch" "$hash"
 jq -cr --argjson idx "$i" '.generations[$idx]|{chain,pipeline,frames}' "$tmp/trace.json"
done
