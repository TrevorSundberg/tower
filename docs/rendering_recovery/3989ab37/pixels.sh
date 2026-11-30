#!/bin/bash
set -eu -o pipefail
# diff count and first pixel come directly from cmp's one-based byte offsets.
# Compare all frames even when one differs; return nonzero after the report.
result=0
for geometry in evidence/"$1"/*.geometry; do
 key=${geometry%.geometry}
 dim=$(sed -nE 's/.*swapchain_width=([0-9]+) swapchain_height=([0-9]+)/\1x\2/p' "$key.chain")
 frame=original
 case "$key" in *-swapped*) frame=swapped;; esac
 reference=reference/"$dim/$frame.rgba"
 test -s "$reference"; test "$(wc -c < "$reference")" = "$(wc -c < "$key.rgba")"
 if cmp -s "$reference" "$key.rgba"; then
    echo "${key##*/} $dim different=0"
 else
    if cmp -l "$reference" "$key.rgba" >"$key.diff"; then exit 1; else test $? = 1; fi
    awk -v key="${key##*/}" -v dim="$dim" -v w="${dim%x*}" 'BEGIN{last=-1} {p=int(($1-1)/4); if(last!=p){if(!count){x=p%w;y=int(p/w)} count++;last=p}} END{print key,dim,"different="count,"first="x","y}' "$key.diff"
    result=1
 fi
done
exit "$result"
