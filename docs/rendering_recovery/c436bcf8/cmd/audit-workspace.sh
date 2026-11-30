#!/bin/bash
# Reduce the Sway, Wayland, SDL and Vulkan records captured by the host tools.
set -euo pipefail
dest=$(realpath "$1")
cmd=$(dirname "$(realpath "$0")")
cd "$dest"
test "$(cat launcher.rc)" = 0
p=$(jq -r .pid initial.json)
jq -e --argjson p "$p" '[..|objects|select(.pid?==$p)]==[]' after.tree >/dev/null
rg -q 'xdg_toplevel@[0-9]+\.close\(' wire
test "$(rg -c '\.get_xdg_surface\(' wire)" = 1
test "$(rg -c '\.get_toplevel\(' wire)" = 1
# Both outputs retain their pre-launch modes, positions and scales through every switch.
summary='map({name,active,rect,scale,transform,current_mode})|sort_by(.name)'
jq -ce "$summary" outputs >topology.json
jq -e 'length==2 and all(.[];.active)' topology.json >/dev/null
for f in *.outputs; do jq -ce "$summary" "$f"|cmp - topology.json; done
awk -f "$cmd/submissions.awk" wire >commits.txt
first_line=$(head -1 commits.txt|cut -d" " -f1); last_line=$(tail -1 commits.txt|cut -d" " -f1)
awk -v a="$first_line" -v b="$last_line" 'NR>=a && NR<=b && /wl_surface@3\.(attach\(nil|destroy)|xdg_toplevel@[0-9]+\.destroy/{exit 1}' wire
jq -r '.generations[]|. as $g|range($g.frames)|$g.chain' retirement.json >chains.txt
test "$(wc -l <chains.txt)" = "$(wc -l <commits.txt)"
paste commits.txt chains.txt >commit-chains.tsv
tags=(short)
for t in long resized resized2; do if [[ -e $t-hidden.wire ]]; then tags+=("$t"); fi; done
printf 'cycle\tsettled_seconds\tSDL_50ms_waits\thidden_commits\trequest_line\tcallback\tattach_line\tcommit_line\tdone_line\tfirst_commit_line\tlater_commits\n'
for t in "${tags[@]}"; do
 jq -e 'any(.[];.name=="3" and .focused and .visible and .output=="HEADLESS-1") and any(.[];.name=="1" and (.visible|not) and .output=="HEADLESS-1")' "$t-hidden.spaces" >/dev/null
 cmp blank.png "$t-blank.png"
 a=$(cat "$t-away.wire"); b=$(cat "$t-hidden.wire")
 c=$(awk -v b="$a" '$1<=b{c=$1} END{print c}' commits.txt); test "$c" -gt 0
 surf=$(awk -v c="$c" '$1==c{print $2}' commits.txt)
 hidden=$(awk -v a="$a" -v b="$b" '$1>a && $1<=b {n++}END{print n+0}' commits.txt); test "$hidden" -eq 0
 awk -v a="$a" -v b="$b" 'NR>a && NR<=b && /\.done\(/{exit 1}' wire
 read -r req cb attach < <(awk -v c="$c" -v surf="$surf" 'NR==c{print rq,cb,al;exit} index($0," -> "surf".frame("){r=NR;id=substr($0,index($0,"wl_callback@"));sub(/\).*/,"",id)} index($0," -> "surf".attach(wl_buffer@"){al=NR;rq=r;cb=id}' wire)
 before=$(cat "$t-away.calls"); after=$(cat "$t-hidden.calls")
 waits=$(sed -n "$((before+1)),${after}p" calls|rg -c 'SDL_WaitEventTimeout\(0, 50\).*=')
 test "$waits" -gt 0
 secs=$(awk -v a="$(cat "$t-away.time")" -v b="$(cat "$t-hidden.time")" 'BEGIN{printf "%.3f",b-a}')
 done_line=-; first=-; later=-
 if [[ -f $t-first.frame ]]; then
  read -r first same buffer extent <"$t-first.frame"; test "$same" = "$surf"
  read -r first_attach done_line < <(awk -v b="$b" -v e="$first" -v cb="$cb" -v surf="$surf" 'NR>b && NR<e{if(index($0,cb".done("))d=NR;if(index($0," -> "surf".attach("))a=NR}NR==e{print a,d;exit}' wire)
  test "$done_line" -gt "$b"; test "$first_attach" -gt "$done_line"
  awk -v c="$c" -v f="$first" '$1>c && $1<=f{n++}END{exit n!=1}' commits.txt
  later=$(awk -v f="$first" -v l="$(cat "$t-later.wire")" '$1>f && $1<=l{n++}END{print n+0}' commits.txt); test "$later" -ge 2
  awk -v c="$c" -v e="$(cat "$t-later.wire")" '$1==c{h=$5} $1>=c && $1<=e && $5!=h{exit 1}' commit-chains.tsv
  jq -es '.[0] as $pre|all(.[];.==$pre)' "$t-"{pre,exposed,first,later}.json >/dev/null
 fi
 printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$t" "$secs" "$waits" "$hidden" "$req" "$cb" "$attach" "$c" "$done_line" "$first" "$later"
done
