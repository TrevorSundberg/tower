#!/bin/bash
set -eu
source .trial/env
export LD_LIBRARY_PATH="$trial_root/tools/xinput/usr/lib/x86_64-linux-gnu"
xdo="$trial_root/tools/xinput/usr/bin/xdotool"
out="$trial_root/evidence/wine/$1"
for n in 1 2; do
 for i in {1..800}; do [[ -f "$out/probe.stdout" ]] && [[ $(rg -c 'before_alt_tab' "$out/probe.stdout" || true) == "$n" ]] && break; sleep .05; done
 [[ $(rg -c 'before_alt_tab' "$out/probe.stdout") == "$n" ]] || exit 1
 sleep .20
 title=$("$xdo" getactivewindow getwindowname)
 echo "X11 before chord $n: $title" >>"$out/x11-control.txt"
 if [[ $n == 1 ]]; then [[ "$title" == 'Tower Vulkan Window' ]]; else [[ "$title" == 'Tower focus observer' ]]; fi
 "$xdo" keydown Alt_L key Tab keyup Alt_L
 sleep .25
 "$xdo" getactivewindow getwindowname >>"$out/x11-control.txt"
done
