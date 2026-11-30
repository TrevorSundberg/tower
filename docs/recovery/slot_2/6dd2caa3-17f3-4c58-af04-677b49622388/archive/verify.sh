#!/bin/bash
# Replay from the checkout root with the packet under .density/out.
set -euo pipefail
d=$PWD/.density
tmp=$(mktemp -d "$d/verify.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
for scale in 1 1.5 2; do
    for mode in plain observed diagnostic; do
        run="$d/out/$mode-$scale/run.jsonl"
        jq -es 'any(.[]; .kind=="result" and .passed==true) and all(.[]; .kind!="pageerror")' "$run" >/dev/null
        jq -es --argjson scale "$scale" '
          [ .[]|select(.kind=="capture") ] as $frames |
          (($frames|map([.tag,.color])|sort) ==
           ((["odd","large","full","restored","reattached"]+(if $scale==1 then ["live1","live1.5","live2"] else [] end)) | [.[] as $tag|["orange","green"][]|[$tag,.]]|sort)) and
          all($frames[]; .queueCompleted and .error=="" and .texture[0:2]==.canvas and
            .canvas==[(.css[2]*.dpr|round),(.css[3]*.dpr|round)] and
            (.fullscreen==(.tag=="full")) and
            (.tag=="full" or (if .tag=="large" then .css[2:4]==[720,450] else .css[2:4]==[511,293] end)))' "$run" >/dev/null
    done
    for f in "$d"/out/plain-"$scale"/*.png; do
        cmp "$f" "$d/out/observed-$scale/${f##*/}"
        cmp "$f" "$d/out/diagnostic-$scale/${f##*/}"
    done
done
bash "$d/out/analyze.sh" >"$tmp/pixels.tsv"
cmp "$d/out/pixels.tsv" "$tmp/pixels.tsv"
awk -F '\t' 'NR>1{
  if ($10=="texels") {n++; pixels+=$11; if ($12!=0) exit 1}
  else {screens++; if($12!=0 && !($3=="live1.5" && $12==2508)) exit 1}
} END{if(n!=36||screens!=108||pixels!=37525960)exit 1}' "$tmp/pixels.tsv"
bash "$d/out/desktop.sh" >"$tmp/desktop.txt"
cmp "$tmp/desktop.txt" "$d/out/desktop.txt"
echo 'Verified 108 compositor captures, 36 texture readbacks and 18 desktop captures.'
