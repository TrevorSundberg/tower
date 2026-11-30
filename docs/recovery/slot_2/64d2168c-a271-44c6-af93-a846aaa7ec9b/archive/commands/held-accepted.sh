#!/bin/bash
set -eu
source .trial/env
export LD_LIBRARY_PATH="$trial_root/tools/xinput/usr/lib/x86_64-linux-gnu"
xdo="$trial_root/tools/xinput/usr/bin/xdotool"
out="$trial_root/evidence/wine/held-accepted"
for i in {1..400}; do [[ -f "$out/game.pid" ]] && break; sleep .02; done
[[ -f "$out/game.pid" ]]
"$xdo" keydown Shift_L
trap '"$xdo" keyup Shift_L' EXIT
for i in {1..500}; do [[ -f "$out/status" ]] && break; sleep .04; done
