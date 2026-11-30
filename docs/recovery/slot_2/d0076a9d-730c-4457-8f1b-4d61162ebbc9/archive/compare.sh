#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
for state in original edited resized; do
    read -r w h < <(jq -r '[.window_rect.width,.window_rect.height]|@tsv' "$state.client.json")
    bytes=$((w*h*3))
    for src in "$state.ppm" "x11/$state.ppm"; do
        sha256sum "$src"
        tail -c "$bytes" "$src" | ./tower-window-pixels "$state" --three-quarter
    done
    hdr=$(($(stat -c %s "$state.ppm") - bytes))
    cmp -n "$hdr" "$state.ppm" "x11/$state.ppm"
    if cmp -l "$state.ppm" "x11/$state.ppm" > "$state.byte-differences"; then :; else test "$?" = 1; fi
    awk -v hdr="$hdr" -v pixels="$((w*h))" '
      function oct(s, k,i) {k=0; for(i=1;i<=length(s);i++) k=k*8+substr(s,i,1); return k}
      {offset=$1-1-hdr; if (offset<0 || offset>=pixels*3) exit 2
       channel=offset%3; delta=oct($2)-oct($3); dif[channel,delta]++; p[int(offset/3)]=1}
      END {for(k in dif) {split(k,a,SUBSEP); print "channel",a[1],"Wayland_minus_X11",a[2],"count",dif[k]}
           print "identical_pixels",pixels-length(p),"of",pixels}' "$state.byte-differences"
done
