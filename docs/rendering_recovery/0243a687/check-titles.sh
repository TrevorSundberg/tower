#!/bin/bash
set -euo pipefail
r=$(realpath "$1"); cd "$r/evidence/$2"
export PATH="$r/sys/usr/bin:$PATH" LD_LIBRARY_PATH="$r/sys/usr/lib/x86_64-linux-gnu"
t=$(mktemp -d "$r/tmp/title.XXXXXX"); trap 'rm -r "$t"' EXIT
while read -r name rest; do
  read -r x y w h < <(jq -r '.deco_rect|[.x,.y,.width,.height]|@tsv' "$name.geometry")
  if ((h==0)); then echo "$name no title rectangle"; continue; fi
  for src in blank "$name"; do
    pngtopnm "$src.png" | pamcut -left "$x" -top "$y" -width "$w" -height "$h" | tail -c "$((w*h*3))" >"$t/$src"
  done
  rc=0; cmp -l "$t/blank" "$t/$name" >"$t/diff" || rc=$?; test "$rc" = 1
  awk -v n="$name" '{p=int(($1-1)/3); if(NR==1 || last!=p){k++;last=p}} END{print n,k,"changed title pixels";exit k==0}' "$t/diff"
done <phases
