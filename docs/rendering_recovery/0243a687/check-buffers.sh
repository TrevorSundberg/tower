#!/bin/bash
set -euo pipefail
r=$(realpath "$1"); cd "$r/evidence/$2"
t=$(mktemp -d "$r/tmp/buffers.XXXXXX"); trap 'rm -r "$t"' EXIT
for tag in resized released fresh; do
 read -r lines < <(awk -v tag="$tag" '$1==tag{print $3}' phases)
 head -n "$lines" wayland.log >"$t/wire"
 read -r line surface buffer extent < <(awk -f "$r/9d/commands/submissions.awk" "$t/wire" | tail -1)
 w=${extent%x*}; h=${extent#*x}
 stride=$(rg -F "create_buffer(new id $buffer, 0, $w, $h, " "$t/wire" | tail -1 | sed -E 's/.*, ([0-9]+), 1\)$/\1/')
 "$r/83/oracle/cpu_rgb" "$w" "$h" >"$t/source.rgb"
 "$r/route/sample_pixels" "$w" "$h" "$stride" "$w" "$h" raw <"$t/source.rgb" >"$t/bgrx"
 n=$((stride*h)); good=0; blank=0
 for f in "$tag".*.bgrx.gz; do
   gzip -dc "$f" >"$t/slot"; test "$(stat -c%s "$t/slot")" -ge "$n"
   if cmp -s -n "$n" "$t/slot" /dev/zero; then ((blank+=1)); else cmp -n "$n" "$t/slot" "$t/bgrx"; ((good+=1)); fi
 done
 ((good>0 && good+blank==5))
 echo "$tag $extent $surface $buffer stride=$stride rendered=$good blank=$blank $(sha256sum <"$t/source.rgb")"
done
