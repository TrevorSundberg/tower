#!/bin/bash
# Run offline with GFXReconstruct 0.9.18, jq, rg, Netpbm and the packet oracle.
set -euo pipefail
cd "$(dirname "$0")/.."
E=$PWD; dir=$(mktemp -d); trap 'rm -r -- "$dir"' EXIT
for tag in baseline decorated borderless; do
 cd "$E/$tag"; old=0
 gfxrecon-convert window.gfxr --output "$dir/all" >"$dir/conversion.log"
 jq -esf "$E/commands/trace.jq" "$dir/all" >"$dir/result"
 cmp retirement.json "$dir/result"
 jq -e '.generations|map(.mode)|.==["VK_PRESENT_MODE_FIFO_KHR","VK_PRESENT_MODE_FIFO_KHR","VK_PRESENT_MODE_FIFO_KHR","VK_PRESENT_MODE_IMMEDIATE_KHR","VK_PRESENT_MODE_IMMEDIATE_KHR","VK_PRESENT_MODE_FIFO_KHR"]' retirement.json >/dev/null
 [[ $(cut -d' ' -f2 phases|sort -u|wc -l) = 1 ]]
 expected='0 1 2 1 0'; [[ $tag != borderless ]] || expected='1 0 2 0 1'
 [[ $tag != baseline ]] || expected='0 2 0'
 [[ $(sed -n 's/^effective_window_mode=//p' game.log|paste -sd' ') == "$expected" ]]
 if rg -q '^ungranted_window_mode=' game.log; then exit 1; fi
 rg -q 'SDL_EVENT_KEY_DOWN .*repeat=true .*keycode=98 ' game.log
 rg -q 'SDL_EVENT_KEY_UP .*keycode=98 ' game.log
 while read -r name id x y w h mode vsync bytes sha dash; do
  pngtopnm "$name.png" | pamdepth 255 | pamtopnm >"$dir/image"
  tail -c "$((w*h*3))" "$dir/image" >"$dir/rgb"
  "$E/oracle/cpu_rgb" "$w" "$h" >"$dir/reference"; cmp "$dir/rgb" "$dir/reference"
  echo "$sha  $dir/rgb" | sha256sum --quiet -c -
  head -c "$bytes" window.gfxr >"$dir/phase.gfxr"
  gfxrecon-convert "$dir/phase.gfxr" --output "$dir/phase" >"$dir/conversion.log" 2>&1
  read -r count chain < <(jq -sr '[.[]|.vkFunc?|select(.name=="vkQueuePresentKHR" and .return=="VK_SUCCESS")]|[length,.[-1].args.pPresentInfo.pSwapchains[0]]|@tsv' "$dir/phase")
  ((count>old)); old=$count
  if [[ $name == resized ]]; then sx=$x; sy=$y; sc=$chain; fi
  if [[ $name == held || $name == released ]]; then [[ $chain == "$sc" ]]; fi
  if [[ $name == restored ]]; then rc=$chain; fi
  if [[ $name == fresh ]]; then [[ $rc == "$chain" ]]; fi
  if [[ $w == 511 ]]; then [[ $x == "$sx" && $y == "$sy" ]]; fi
  echo "$tag $name $count $chain $w $h $x $y $sha"
 done <phases
done
