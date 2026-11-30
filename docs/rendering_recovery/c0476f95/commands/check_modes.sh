#!/bin/bash
set -eu
source "$W/out/commands/env.sh"
cd "$W/out"
mkdir sweeps; cd sweeps
l="Z:${P//\//\\}\\Open Shader.cmd"
tr -d '\r' <../sdl-modes.txt | awk '$1=="offered"{print $3,$4,$5,$6}' | sort -nu -k1,1 -k2,2 -k3,3 -k4,4 > offers
printf 'width\theight\tnum\tden\texit\teffective\tframes\tresult\n' >results.tsv
while read -r w h n d; do
  tag="${w}x${h}-${n}-${d}"; rc=0
  printf '%q ' "$WINELOADER" cmd /d /c call "$l" --exclusive "$w" "$h" "$n" "$d" --frames 8 > "$tag.cmdline"
  timeout -k 2 30 "$WINELOADER" cmd /d /c call "$l" --exclusive "$w" "$h" "$n" "$d" --frames 8 >"$tag.log" 2>"$tag.err" || rc=$?
  tr -d '\r' <"$tag.log" >"$W/build/sweep.txt"
  eff=$(sed -n 's/^effective_window_mode=//p' "$W/build/sweep.txt")
  frames=$(sed -n 's/^presented_frames=//p' "$W/build/sweep.txt")
  result=failed
  if [[ $rc == 0 && $eff == 3 && $frames == 8 ]] && rg -qx "display_width=$w" "$W/build/sweep.txt" && rg -qx "display_height=$h" "$W/build/sweep.txt" && rg -qx "refresh_numerator=$n" "$W/build/sweep.txt" && rg -qx "refresh_denominator=$d" "$W/build/sweep.txt"; then result=granted; fi
  if rg -q '^requested exclusive resolution and refresh unavailable|^window manager did not grant|^enter exclusive fullscreen' "$W/build/sweep.txt"; then result=offered_but_refused; fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$w" "$h" "$n" "$d" "$rc" "$eff" "$frames" "$result" >>results.tsv
  xrandr | head -n2 >"$tag.after"
  rg -q 'current 1280 x 800' "$tag.after"
done <offers
awk 'NR>1 && $NF!="granted"{bad=1}END{exit bad}' results.tsv
