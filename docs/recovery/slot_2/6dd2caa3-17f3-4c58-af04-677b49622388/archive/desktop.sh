#!/bin/bash
set -euo pipefail
d=$PWD/.density
printf 'run tag x y width visible_height pixels different first max_channel_delta\n'
for scale in 1 1.5 2; do
  # The native top bars occupy 56, 84 or 112 root pixels. The green
  # restored rectangle starts at the (blue/ivory) left edge and top diagonal.
  case "$scale" in
    1) top=56; h=1704; x=46; y=328; w=511; wh=293;;
    1.5) top=84; h=1677; x=69; y=492; w=767; wh=440;;
    2) top=112; h=1648; x=92; y=656; w=1022; wh=586;;
  esac
  for mode in plain observed diagnostic; do
    for tag in restored full; do
      left=$x; start=$y; width=$w; height=$wh
      if [[ $tag == full ]]; then left=0; start=$top; width=2400; height=$h; fi
      visible=$height; if ((start+visible>1760)); then visible=$((1760-start)); fi
      python3 -c 'from PIL import Image; import sys; x,y,w,h=map(int,sys.argv[3:]); im=Image.open(sys.argv[1]); open(sys.argv[2],"wb").write(im.crop((x,y,x+w,y+h)).convert("RGB").tobytes())' "$d/out/$mode-$scale/$tag-green-desktop.png" "$d/decoded/root.rgb" "$left" "$start" "$width" "$visible"
      head -c "$((width*visible*3))" "$d/decoded/$width-$height-green.rgb" > "$d/decoded/visible.rgb"
      rc=0; result=$("$d/oracle/compare" "$d/decoded/visible.rgb" "$d/decoded/root.rgb") || rc=$?
      [[ $rc != 2 ]]; if [[ $tag == restored ]]; then test "$rc" = 0; fi
      echo "$mode-$scale $tag $left $start $width $visible $result"
    done
  done
done
