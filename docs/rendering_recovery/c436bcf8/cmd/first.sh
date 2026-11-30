#!/bin/bash
set -eu
tag=$1 dims=$2 pid=$3 launch=$4 start=$5 cmd=$6
end=$((SECONDS+5))
while ! awk -f "$cmd/submissions.awk" wire | awk -v start="$start" -v dims="$dims" '$1>start && $4==dims {found=1}END{exit !found}'; do
 ((SECONDS<end)) || exit 1
 sleep .002
done
kill -STOP "$launch"
trap 'kill -CONT "$launch"' EXIT
for ((j=0;j<250;j++)); do rg -q '^State:.*tracing stop' /proc/"$pid"/status && break; sleep .002; done
rg -q '^State:.*tracing stop' /proc/"$pid"/status
wc -l <wire >"$tag.stop"
sleep .50
swaymsg -t get_tree -r | jq -ce --argjson p "$pid" '.nodes[]|select(.type=="output")|.name as $o|..|objects|select(.pid?==$p and .shell=="xdg_shell")|{output:$o,id,pid,focused,fullscreen_mode,rect,window_rect,deco_rect}' >"$tag.json"
grim -s 1 -o HEADLESS-1 "$tag.A.png"
wc -l <wire |cmp - "$tag.stop"
awk -f "$cmd/submissions.awk" wire | awk -v start="$start" -v dims="$dims" '$1>start && $4==dims{print;n++}END{exit n!=1}' >"$tag.frame"
