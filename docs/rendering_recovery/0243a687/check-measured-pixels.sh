#!/bin/bash
set -euo pipefail
r=$(realpath "$1"); e="$r/evidence"
export PATH="$r/sys/usr/bin:$PATH" LD_LIBRARY_PATH="$r/sys/usr/lib/x86_64-linux-gnu"
t=$(mktemp -d "$r/tmp/measured.XXXXXX"); trap 'rm -r "$t"' EXIT
for png in "$e"/{timing,normal-timing}/*.png "$e"/control-*/{asan,baselineasan}.png "$e"/tsan-retry-*/tsan.png; do
 [[ -e $png ]] || continue
 geo=${png%.png}.geometry
 read -r x y w h < <(tail -1 "$geo"|jq -r '[.rect.x+.window_rect.x,.rect.y+.window_rect.y,.window_rect.width,.window_rect.height]|@tsv')
 pngtopnm "$png" | pamcut -left "$x" -top "$y" -width "$w" -height "$h" | tail -c "$((w*h*3))" >"$t/rgb"
 if [[ $png == */castle* ]]; then
   "$r/build/castle_rgb" "$w" "$h" 0 >"$t/ref"
   if ! cmp -s "$t/ref" "$t/rgb"; then "$r/build/castle_rgb" "$w" "$h" 1 >"$t/ref"; fi
 else "$r/83/oracle/cpu_rgb" "$w" "$h" >"$t/ref"; fi
 cmp "$t/ref" "$t/rgb"; echo "${png#"$e/"} ${w}x$h $(sha256sum <"$t/rgb")"
done
