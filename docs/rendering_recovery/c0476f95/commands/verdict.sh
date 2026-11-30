#!/bin/bash
set -euo pipefail
cd "$W/out/$1"
# Scope expectations to the two observed backend policies.
case "$1" in
  exclusive) mode=3; iconic=1; window='800 600';;
  desktop) mode=2; iconic=0; window='1280 800';;
  *) exit 2;;
esac
test "$(tr -d '\r' < game.log | sed -n 's/^effective_window_mode=//p' | paste -sd' ')" = "$mode 0 $mode 0"
test "$(tr -d '\r' < game.log | sed -n 's/^present_mode=//p' | paste -sd' ')" = "2 2 2 2 0 2 2"
test "$(awk '/^full /{print $2,$3}' pixels)" = "$window"
test "$(awk '/^restored /{print $2,$3}' pixels)" = "511 293"
game=$(sed -n 's/^game=\([0-9]*\).*/\1/p' initial.win)
for p in initial full back restored; do rg -q "^game=$game .* foreground=$game .* iconic=0 " "$p.win"; done
other=$(sed -n 's/.* foreground=\([0-9]*\) .*/\1/p' away_start.win)
test -n "$other" && test "$other" != "$game"
for p in away_start away_end; do rg -q "^game=$game .* foreground=$other .* iconic=$iconic " "$p.win"; done
rg -q ' alt=0 tab=0 enter=0 v=0$' back.win
rg -q ' v=-[0-9]+$' held.win
diff <(cut -d' ' -f1-14 resized.win) <(cut -d' ' -f1-14 restored.win)
rg -q '0x' away_start.prop
events=$(awk '/^SDL EVENT: SDL_EVENT_WINDOW_(MINIMIZED|RESTORED|FOCUS_GAINED|FOCUS_LOST) /{print $3}' stderr.log | sed s/SDL_EVENT_WINDOW_// | paste -sd' ')
if [[ "$iconic" = 1 ]]; then
    test "$events" = 'FOCUS_GAINED FOCUS_LOST MINIMIZED RESTORED FOCUS_GAINED'
    rg -q 'IsUnMapped' away_end.geom; rg -q '_NET_WM_STATE_HIDDEN' away_end.prop
else
    test "$events" = 'FOCUS_GAINED FOCUS_LOST FOCUS_GAINED'
    rg -q 'IsViewable' away_end.geom; rg -q 'window state: Normal' away_end.prop
fi
awk -v hidden="$iconic" 'NR>1 {
  bytes[$1]=$3;a[$1]=$4;s[$1]=$5;p[$1]=$6;w[$1]=$7;idle[$1]=$8;queueIdle[$1]=$9;chain[$1]=$10
}
END{
  b="away_start";e="away_end"
  if (!p[b] || p["back"]<=p[e] || chain["held"]!=chain[b] || chain[b]!=chain[e] || chain[e]!=chain["back"] || idle["held"]!=idle["back"] || queueIdle["exit"]!=0) exit 1
  if(hidden && (bytes[b]!=bytes[e] || a[b]!=a[e] || s[b]!=s[e] || p[b]!=p[e] || w[b]!=w[e])) exit 1
  if(!hidden && (a[b]>=a[e] || s[b]>=s[e] || p[b]>=p[e] || w[b]>=w[e])) exit 1
  if(a["exit"]!=s["exit"] || s["exit"]!=p["exit"] || w["exit"]!=2*p["exit"] || idle["exit"]!=7) exit 1
}' counts.tsv
echo "$1 focus, policy, input, mode restoration and driver boundary checks passed"
