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
awk -f "$cmds/submissions.awk" wayland.log >"$tmp/submitted"
names=(01-initial 02-A-resized 03-A-full 04-A-restored 05-B-moved 06-B-full 07-B-restored 08-A-returned)
outputs=(1 1 1 1 2 2 2 1)
widths=(720 511 1600 511 511 1280 511 511)
heights=(450 293 1000 293 293 720 293 293)
modes=(0 0 1 0 0 1 0 0)
if [[ -e 09-A-full-again.geometry ]]; then
 names+=(09-A-full-again 10-A-restored-again)
 outputs+=(1 1); widths+=(1600 511); heights+=(1000 293); modes+=(1 0)
 cmp 08-A-returned.geometry 10-A-restored-again.geometry
fi
# SDL may start at the maximum output scale until the first surface enter.
jq -e --argjson n "$(rg -c '^swapchain_width=' game.log)" '(.generations|length)==$n' "$tmp/trace.json" >/dev/null
for i in "${!names[@]}"; do
 tag=${names[i]} o=${outputs[i]} cw=${widths[i]} ch=${heights[i]} f=${modes[i]}
 # Recompute output ancestry and client geometry from the raw compositor snapshot.
 jq -ce --argjson pid "$pid" '.nodes[]|select(.type=="output")|.name as $o|..|objects|select(.pid?==$pid and .shell=="xdg_shell")|{output:$o,id,pid,focused,fullscreen_mode,border,rect,window_rect,deco_rect}' "$tag.tree" | cmp - "$tag.geometry"
 jq -se --arg output "HEADLESS-$o" --argjson id "$container" --argjson w "$cw" --argjson h "$ch" --argjson f "$f" 'length==1 and (.[0]|.id==$id and .output==$output and .focused and .fullscreen_mode==$f and .window_rect.width==$w and .window_rect.height==$h)' "$tag.geometry" >/dev/null
 jq -e 'sort_by(.name)|map([.name,.active,.scale,.rect.x,.rect.y,.rect.width,.rect.height,.current_mode.width,.current_mode.height,.current_mode.refresh])==[["HEADLESS-1",true,1,0,0,1600,1000,1600,1000,60000],["HEADLESS-2",true,2,1600,128,1280,720,2560,1440,60000]]' "$tag.outputs" >/dev/null
 read -r ox oy < <(jq -r --arg o "HEADLESS-$o" '.[]|select(.name==$o)|[.rect.x,.rect.y]|@tsv' "$tag.outputs")
 read -r x y < <(jq -r '[.rect.x+.window_rect.x,.rect.y+.window_rect.y]|@tsv' "$tag.geometry")
 for k in 1 2; do
   pngtopnm "$tag.$k.png" >"$tmp/$k.ppm"
   read -r sw sh < <(pamfile -machine "$tmp/$k.ppm" | awk '{print $4,$5}')
   if ((k==1)); then test "$sw $sh" = '1600 1000'; else test "$sw $sh" = '2560 1440'; fi
 done
 other=$((3-o))
 pngtopnm "baseline.$other.png" | cmp - "$tmp/$other.ppm"
 scale=$(jq -r --arg o "HEADLESS-$o" '.[]|select(.name==$o)|.scale' "$tag.outputs")
 pw=$((cw*scale)); ph=$((ch*scale))
 px=$(((x-ox)*scale)); py=$(((y-oy)*scale))
 pamcut -left "$px" -top "$py" -width "$pw" -height "$ph" "$tmp/$o.ppm" | pamdepth 255 | pamtopnm >"$tmp/client.ppm"
 tail -c "$((pw*ph*3))" "$tmp/client.ppm" >"$tmp/client.rgb"
 "$input/cpu_rgb" "$pw" "$ph" | cmp - "$tmp/client.rgb"
 hash=$(sha256sum "$tmp/client.rgb"|cut -d' ' -f1)
 if ((scale==1)); then
   awk -v sz="${pw}x${ph}" -v digest="RGB=$hash" '$4==sz && $5==digest {seen=1} END{exit !seen}' "$input/ab4e9d21-checks.txt"
 else
   { printf 'P6\n%s %s\n255\n' "$cw" "$ch"; "$input/cpu_rgb" "$cw" "$ch"; } | pamenlarge "$scale" | pamdepth 255 | pamtopnm >"$tmp/replicated.ppm"
   tail -c "$((pw*ph*3))" "$tmp/replicated.ppm" >"$tmp/replicated.rgb"
   if cmp -s "$tmp/replicated.rgb" "$tmp/client.rgb"; then echo "low-density pixel replication at $tag" >&2; exit 1; else test "$?" = 1; fi
 fi
 head -n "$(cat "$tag.game-lines")" game.log >"$tmp/state"
 gen=$(( $(rg -c '^swapchain_width=' "$tmp/state") - 1 ))
 display=$(rg '^swapchain_display=' "$tmp/state"|tail -1)
 if ((i==0)); then display_a=$display; fi
 if ((o==1)); then test "$display" = "$display_a"; else
   if ((i==4)); then display_b=$display; fi
   test "$display" != "$display_a" && test "$display" = "$display_b" || exit 1
 fi
 for pair in "swapchain_width=$pw" "swapchain_height=$ph" "effective_window_mode=$((f*2))"; do test "$(rg "^${pair%=*}=" "$tmp/state" | tail -1)" = "$pair"; done
 jq -e --argjson idx "$gen" --argjson w "$pw" --argjson h "$ph" '.generations[$idx].extent=={width:$w,height:$h}' "$tmp/trace.json" >/dev/null
 if [[ -f sdl.calls ]]; then
   head -n "$(cat "$tag.sdl-lines")" sdl.calls >"$tmp/calls"
   for getter in SDL_GetWindowSize SDL_GetWindowSizeInPixels; do
     dims="$cw, $ch"; if [[ $getter == *InPixels ]]; then dims="$pw, $ph"; fi
     rg -- "->$getter\(" "$tmp/calls" | tail -1 | rg -F ", $dims)" | rg -F "= '\001'" >/dev/null
   done
   wl=$(awk -v limit="$(cat "$tag.wl-lines")" '$1<=limit {last=$4} END{print last}' "$tmp/submitted")
   test "$wl" = "${pw}x${ph}"
 fi
 printf '%s HEADLESS-%s global=%s,%s crop=%s,%s logical=%sx%s pixel=%sx%s RGB=%s %s ' "$tag" "$o" "$x" "$y" "$px" "$py" "$cw" "$ch" "$pw" "$ph" "$hash" "$display"
 jq -cr --argjson idx "$gen" '.generations[$idx]|{chain,pipeline,frames}' "$tmp/trace.json"
done
