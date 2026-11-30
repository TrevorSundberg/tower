#!/bin/bash
set -euo pipefail
source .lsan/out/env.sh
for entry in baseline:480775 address:480785; do
 label=${entry%:*}; pid=${entry#*:}
 awk '/generating link map/{name=$2; sub(/^file=/,"",name)} /dynamic: .*base: .*size:/{print $5,$7,name}' "$root/input/sanitizers/maps.$pid" |
 while read -r base size name; do printf '%x %x %x %s\n' "$base" "$((base+size))" "$base" "${name##*/}"; done > "$o/original-$label.ranges"
 "$w/maps" "$o/original-$label.ranges" "$root/input/log/lsan-$label.log" > "$o/original-$label.stacks"
done
for dir in "$o"/*/ "$o"/pilot-150/*/; do
 [[ -f $dir/maps && -f $dir/time ]] || continue
 awk '($3=="00000000" && $6 ~ /^\//){base[$6]=$1;sub(/-.*/,"",base[$6])} ($2 ~ /x/ && $6 in base){split($1,r,"-");n=split($6,p,"/");print r[1],r[2],base[$6],p[n]}' "$dir/maps" > "$dir/ranges"
 "$w/maps" "$dir/ranges" "$dir/loader.log" > "$dir/stacks"
done
