#!/bin/bash
set -euo pipefail
source "$ENVFILE"
cd "$1"; shift; t=$(mktemp -d); trap 'rm -r "$t"' EXIT
for tag; do
 read -r o sx sy cw ch < <(jq -r '[.output,.rect.x+.window_rect.x,.rect.y+.window_rect.y,.window_rect.width,.window_rect.height]|@tsv' "$tag.json")
 if [[ $o == HEADLESS-1 ]]; then img=A; x=$sx; y=$sy; dw=$cw; dh=$ch; sw=$cw; sh=$ch
 else img=B; sx=$((sx-1600)); sy=$((sy-128)); x=$(((sx*3+1)/2)); y=$(((sy*3+1)/2)); dw=$((((sx+cw)*3+1)/2-x)); dh=$((((sy+ch)*3+1)/2-y)); sw=$(((3*cw+1)/2)); sh=$(((3*ch+1)/2)); fi
 if [[ -e $tag.frame ]]; then read -r line surf buf extent < "$tag.frame"; sw=${extent%x*}; sh=${extent#*x}; fi
 if [[ $img == A && $x -ge 1600 ]]; then cmp blank.png "$tag.A.png"; echo "$tag fully hidden $x $y $cw $ch"; continue; fi
 "$w/parent/input/cpu_rgb" "$sw" "$sh" >"$t/src"
 "$w/packet/sample_pixels" "$sw" "$sh" "$((sw*4))" "$dw" "$dh" linear <"$t/src" >"$t/expected"
 pngtopnm "$tag.$img.png" | pamcut -left "$x" -top "$y" -width "$dw" -height "$dh" | pamdepth 255 | pamtopnm | tail -c "$((dw*dh*3))" >"$t/actual"
 cmp "$t/actual" "$t/expected"; echo "$tag output=$o x=$x y=$y px=${dw}x${dh} src=${sw}x${sh} $(sha256sum <"$t/actual")"
done
