#!/bin/bash
set -euo pipefail
cd "$1"
while read -r bytes pc; do
 while read -r region perm offset dev ino path; do
  [[ $perm == *x* ]] || continue; lo=${region%-*}; hi=${region#*-}
  if ((pc>=16#$lo && pc<16#$hi)); then
    printf '%s %s %s +0x%x\n' "$bytes" "$pc" "$path" "$((pc-16#$lo+16#$offset))"; break
  fi
 done <libs.maps
done < <(awk '/^(Direct|Indirect) leak of/{n=$4} n && $1=="#1"{print n,$2;n=0}' wire)
