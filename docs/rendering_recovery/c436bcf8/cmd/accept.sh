#!/bin/bash
set -euo pipefail
root=$(realpath "$1"); cd "$root"
rg -q 'close deadline missed' old-hidden/times
rg 'vkQueuePresentKHR.*<no return' old-hidden/calls
rg '\+\+\+ killed by SIGKILL' old-hidden/calls
for d in final-hidden direct-1 direct-2 direct-3 direct-nolayers; do
 (cd "$d"
  jq -e '.output=="HEADLESS-1" and .fullscreen_mode==0 and .rect.x+.window_rect.x>=1600' restored.json resized.json >/dev/null
  cmp blank.png restored.A.png; cmp blank.png resized.A.png
  rg -q 'xdg_toplevel@[0-9]+\.close\(' wire
  test "$(cat launcher.rc)" = 0
  if [[ -f calls ]]; then rg -q 'exited \(status 0\)' calls; fi
  p=$(jq -r .pid restored.json)
  jq -e --argjson p "$p" '[..|objects|select(.pid?==$p)]==[]' after.tree >/dev/null
  awk -v run="$d" '$2~/^\[pid=/ && $3=="kill"{s=$1} $2=="exit"{e=$1}END{if(!s||e<=s||e-s>=6)exit 1; printf "%s hidden close %.3f ms\n",run,1000*(e-s)}' times)
done
for d in old-control final-control unrelated-B; do
 jq -es '.[0].id==.[1].id and .[0].rect==.[1].rect and .[0].window_rect==.[1].window_rect and .[1].output=="HEADLESS-2"' "$d/odd.json" "$d/restored.json" >/dev/null
done
for tag in migrated first-restored first-resized; do rg "^$tag " first-visible/pixels.txt; done
cat migration/pixels.txt
