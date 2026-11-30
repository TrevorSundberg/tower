#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
tmp=$(mktemp -d); trap 'rm -r "$tmp"' EXIT
bash raw/analyze.sh visible >"$tmp/visible.tsv"
cmp raw/visible.tsv "$tmp/visible.tsv"
awk -F '\t' 'NR>1 && $5==0{n++; if ($10!=255 || $11!=255 || $13!=0 || $16!=0) bad=1} END{exit n!=20 || bad}' "$tmp/visible.tsv"
jq -se '
  [.[]|select(.kind=="capture")] as $f |
  ($f|map([.tag,.color]))==(["A","B","full","restored","returned"]|[.[] as $t|["orange","green"][]|[$t,.]]) and
  ($f|map(.geo.id)|unique|length)==1 and ($f|map(.geo.pid)|unique|length)==1 and
  all($f[]; .geo.shell=="xdg_shell" and .error=="" and .queueCompleted and .usage==16 and .format=="rgba8unorm" and
   (if .tag=="full" then .fullscreen and .geo.fullscreen==1 and .canvas==[2160,1440]
    else .fullscreen==false and .geo.fullscreen==0 and .css[2:4]==[511,293] end) and
   (if .tag=="A" or .tag=="returned" then .geo.output=="HEADLESS-1" and .dpr==1 and .canvas==[511,293]
    else .geo.output=="HEADLESS-2" and .dpr==1.5 and (.fullscreen or .canvas==[767,440]) end)) and
  any(.[]; .kind=="adapter" and .adapter.backend=="vulkan" and .adapter.isFallbackAdapter==false) and
  any(.[]; .kind=="completed")' raw/visible/run.jsonl >/dev/null
bash raw/analyze.sh x-stock w-stock w-diagnostic2 w-continuous >"$tmp/control.tsv"
cmp raw/control.tsv "$tmp/control.tsv"
awk -F '\t' 'NR>1 {
 if ($1=="x-stock" || $4=="texture") { if ($13!=0 || $10!=255 || $11!=255) exit 1; matched++ }
 else { if ($13!=$12) exit 1; failed++ }
} END{if(matched!=6||failed!=16)exit 1}' "$tmp/control.tsv"
echo 'Both fixed colors matched on all five Wayland checkpoints, in both capture channels. Original mixed control outcome reproduced.'
