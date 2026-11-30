#!/usr/bin/env bash
set -euo pipefail
. .work/paths
cd /
for mode in push default; do
 args=(); count=3
 if [[ $mode == push ]]; then args=(--push-colors 2643169 5941784); count=95; fi
 gdb -nx -batch -x "$E/trace.gdb" --args "$L/after" "${args[@]}" --frames "$count" > "$E/trace-$mode.log" 2>&1
 grep -Fx "presented_frames=$count" "$E/trace-$mode.log"
done
grep -Fx 'layout sets=0 ranges=1 stage=16 offset=0 bytes=4' "$E/trace-push.log"
grep -Fx 'layout sets=0 ranges=0' "$E/trace-default.log"
awk '/^push /{if (p || $4!=16 || $5!=0 || $6!=4) exit 1; b=$7 $8 $9 $10; if(b!=(d<90?"e1542800":"18aa5a00"))exit 1; cmd=$2;p++} /^draw /{if(!p || cmd!=$2 || $3!=3 || $4!=1 || $5!=0 || $6!=0)exit 1; p=0; d++} END{if(p || d!=95)exit 1}' "$E/trace-push.log"
test "$(grep -c '^draw ' "$E/trace-default.log")" = 3
if grep '^push ' "$E/trace-default.log"; then exit 1; fi
