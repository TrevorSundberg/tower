#!/bin/bash
# Verify completed calls, native geometry, compositor output and both pixel oracles.
set -euo pipefail
r=$(realpath "$1"); tag=$2; e="$r/evidence"; cd "$e/$tag"
t=$(mktemp -d "$r/tmp/audit.XXXXXX"); trap 'rm -r "$t"' EXIT
export PATH="$r/sys/usr/bin:$PATH" LD_LIBRARY_PATH="$r/sys/usr/lib/x86_64-linux-gnu"
shader=true; [[ $tag != *castle* ]] || shader=false
gfxrecon-convert window.gfxr --output "$t/vk" >conversion.log 2>&1
jq -es --argjson shader "$shader" -f "$r/9d/commands/trace.jq" "$t/vk" >retirement.json
if $shader; then
 jq -esf "$r/83/commands/trace.jq" "$t/vk" >queues.json
 gfxrecon-extract --dir "$t/modules" window.gfxr >modules.log
 cmp "$t/modules/sh8" "$r/game/Tower shaders/triangle.spv"
 cmp "$t/modules/sh9" "$r/game/Tower shaders/color.spv"
fi
jq -cs '[.[]|.vkFunc?|select(.name=="vkQueuePresentKHR" or .name=="vkQueueSubmit")|.args.queue]|unique|if length==1 then .[0] else error("queue identity") end' "$t/vk" >queue
awk -f "$r/9d/commands/submissions.awk" wayland.log >commits.tsv
jq -r '.generations[]|. as $g|range(.frames)|"\($g.extent.width)x\($g.extent.height)"' retirement.json | cmp - <(cut -d' ' -f4 commits.tsv)
test "$(awk '{print $2}' commits.tsv | sort -u | wc -l)" = 1
test "$(awk -F'[(),]' '/->SDL_GetWindowFlags\(/{print $2}' sdl.calls |sort -u|wc -l)" = 1
pid=$(jq -r .pid initial.geometry); id=$(jq -r .id initial.geometry)
jq -e --argjson p "$pid" 'all(..|objects;.pid? != $p)' after.tree >/dev/null
rg -q '^wayland$' game.log; rg -q 'SDL_GetCurrentVideoDriver.*= "wayland"' sdl.calls
rg -q 'xdg_toplevel@[0-9]+\.close\(' wayland.log; rg -q 'exited \(status 0\)' tracee.exit
rg -q libVkLayer_khronos_validation libs.maps
if rg -i 'VUID-|Validation (Error|Warning)|SYNC-HAZARD' game.log wayland.log; then exit 2; fi
rg 'SDL_EVENT_KEY_DOWN .*repeat=true .*keycode=98 ' wayland.log | wc -l >repeats
rg -q 'SDL_EVENT_KEY_UP .*keycode=98 ' wayland.log
test "$(rg -c 'SDL_EVENT_KEY_DOWN .*repeat=false .*keycode=98 ' wayland.log)" = 3
wirecount=3; if [[ $tag == *borderless* || $tag == policy ]]; then wirecount=4; fi
test "$(rg -c 'zxdg_toplevel_decoration_v1@[0-9]+\.set_mode\(' wayland.log)" = "$wirecount"
test "$(rg -c 'zxdg_toplevel_decoration_v1@[0-9]+\.configure\(' wayland.log)" = "$wirecount"
pngtopnm blank.png >"$t/blank"
printf 'phase\tSDLflags\tSDLmode\trequest\tconfigure\tborder\ttitlePx\tframeOutsideClient\tclient\tSDLlogical\tSDLdrawable\twlBuffer\tchain\tpresents\tRGB\tpixels\n' >audit.tsv
old=0; failed=0
while read -r name g w s bytes; do
 geo="$name.geometry"; jq -e --argjson c "$id" --argjson p "$pid" '.id==$c and .pid==$p and .type=="floating_con" and .focused' "$geo" >/dev/null
 head -n "$w" wayland.log >"$t/wl"; head -n "$s" sdl.calls >"$t/sdl"; head -n "$g" game.log >"$t/game"
 flags=$(rg 'SDL_GetWindowFlags.*= [0-9]+$' "$t/sdl"|tail -1|awk '{print $NF}')
 mode=$(rg '^effective_window_mode=' "$t/game"|tail -1|cut -d= -f2)
 case $mode in 0) (( (flags & 17)==0 ));; 1) (( (flags & 17)==16 ));; 2) (( (flags & 1)==1 ));; *) exit 1;; esac
 request=$(rg 'zxdg_toplevel_decoration_v1@[0-9]+\.set_mode\(' "$t/wl"|tail -1|sed -E 's/.*\(([0-9]+)\)/\1/')
 config=$(rg 'zxdg_toplevel_decoration_v1@[0-9]+\.configure\(' "$t/wl"|tail -1|sed -E 's/.*\(([0-9]+)\)/\1/')
 case $name in initial|resized|fresh|v) expected=$((wirecount-3));; fullscreen*) expected=2;; *) expected=$((4-wirecount));; esac
 test "$mode" = "$expected"; test "$request" = "$config"
 if ((mode != 2)); then test "$config" = "$((2-mode))"; fi
 read -r x y cw ch title border < <(jq -r '[.rect.x+.window_rect.x,.rect.y+.window_rect.y,.window_rect.width,.window_rect.height,.deco_rect.height,.border]|@tsv' "$geo")
 getsize(){ rg "$1\(.*= " "$t/sdl" | tail -1 | sed -E "s/.*0x[0-9a-f]+, ([0-9]+), ([0-9]+)\).*/\1x\2/"; }
 logical=$(getsize SDL_GetWindowSize); drawable=$(getsize SDL_GetWindowSizeInPixels)
 read -r count buf < <(awk -v n="$w" '$1<=n {k++;b=$4} END{print k,b}' commits.tsv)
 ((count>old)); old=$count
 chain=$(jq -r --argjson k "$count" '[.generations[]|. as $g|range(.frames)|$g.chain][$k-1]' retirement.json)
 test "$drawable" = "$buf"
 pngtopnm "$name.png" >"$t/output"
 pamcut -left "$x" -top "$y" -width "$cw" -height "$ch" "$t/output" >"$t/crop"
 tail -c "$((cw*ch*3))" "$t/crop" >"$t/rgb"
 hash=$(sha256sum <"$t/rgb"|cut -d' ' -f1)
 pnmpaste "$t/crop" "$x" "$y" "$t/blank" >"$t/unframed"
 outside=yes; cmp -s "$t/output" "$t/unframed" && outside=no
 if [[ $title -gt 0 ]]; then test "$outside" = yes; else test "$outside" = no || failed=1; fi
 pixels=match
 if $shader; then
   "$r/83/oracle/cpu_rgb" "$cw" "$ch" >"$t/reference"; cmp -s "$t/reference" "$t/rgb" || pixels=mismatch
 else
   "$r/build/castle_rgb" "$cw" "$ch" 0 >"$t/reference"
   if ! cmp -s "$t/reference" "$t/rgb"; then
     "$r/build/castle_rgb" "$cw" "$ch" 1 >"$t/reference"; cmp -s "$t/reference" "$t/rgb" || pixels=mismatch
   fi
 fi
 printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$flags" "$mode" "$request" "$config" "$border" "$title" "$outside" "${cw}x$ch" "$logical" "$drawable" "$buf" "$chain" "$count" "$hash" "$pixels" >>audit.tsv
 if [[ $pixels != match || $logical != "${cw}x$ch" ]]; then failed=1; fi
done <phases
exit "$failed"
