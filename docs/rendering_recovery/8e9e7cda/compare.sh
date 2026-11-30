#!/bin/bash
set -euo pipefail
b=$1
cd "$b/out"
printf '%s\n' $'arm\ttarget_ms\ttrigger_frame\tchain\tack_serial\trequest_to_ready_ms\tready_to_feedback_ms\tfeedback_to_commit_ms\tquiet_frame_to_next_ms\tcapture_frame_to_next_ms\tlock_sway_time\tunlock_sway_time' >paired.tsv
for arm in fixed resize; do
 q="$arm-quiet"; c="$arm-capture"
 for e in "$q" "$c"; do
   awk -F'\t' 'NR>1{if(($11=="VK_SUBOPTIMAL_KHR")!=($22!="-") || ($11!="VK_SUCCESS" && $11!="VK_SUBOPTIMAL_KHR"))exit 1}' "$e/frames.tsv"
   awk -F'\t' '($9=="same_size")!=($8=="VK_SUBOPTIMAL_KHR"){exit 1}' "$e/chains.tsv"
   n=0; if [[ $e == *capture ]]; then n=4; fi
   test "$(rg -c 'locks: 1\)' "$e/scanout.log")" -eq $((n+2))
   test "$(rg -c 'locks: 0\)' "$e/scanout.log")" -eq $((n+2))
   test "$(awk '$7!=0 {s+=$7}END{print s+0}' "$e/chains.tsv")" -eq "$n"
   test "$(rg -c 'get_xdg_surface\(new id' "$e/game.stderr")" = 1
   test "$(rg -c '\.get_toplevel\(new id' "$e/game.stderr")" = 1
 done
 mapfile -t lock < <(awk '/locks: 1\)/{print $1}' "$c/scanout.log")
 mapfile -t unlock < <(awk '/locks: 0\)/{print $1}' "$c/scanout.log")
 i=0
 while read -r stamp w h rgb sum request ready before before_ms trigger after_ms; do
   ((i+=1))
   read -r chain ack fb cm < <(awk -F'\t' -v f="$trigger" 'NR>1 && $1==f && $11=="VK_SUBOPTIMAL_KHR"{print $4,$19,$22,$21}' "$c/frames.tsv")
   qdelta=$(awk -v f="$trigger" '$1==f+1 && $2=="reuse" {print $3}' "$q/intervals.tsv")
   cdelta=$(awk -v f="$trigger" '$1==f+1 && $2=="same_size" {print $3}' "$c/intervals.tsv")
   test -n "$qdelta" && test -n "$cdelta"
   awk -v arm="$arm" -v target="$stamp" -v f="$trigger" -v chain="$chain" -v ack="$ack" -v a="$request" -v z="$ready" -v fb="$fb" -v cm="$cm" -v q="$qdelta" -v c="$cdelta" -v l="${lock[$i]}" -v u="${unlock[$i]}" 'BEGIN{if(a>=z || z>=fb || fb>=cm || c=="" || q=="")exit 1;printf "%s\t%d\t%d\t%d\t%d\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%s\t%s\n",arm,target,f,chain,ack,z-a,fb-z,cm-fb,q,c,l,u}' >>paired.tsv
 done < <(tail -n+2 "$c/freshness.tsv")
 test "$i" -eq 4
done
