#!/bin/bash
set -eu
source .trial/env
r="$trial_root/evidence/replay"
mkdir -p "$r"
cp "$trial_root/baseline.exe" "$trial_root/package/baseline.exe"
run() {
 local src=$1 command=$2 hz=$3 expected=$4 label=$5 status
 mkdir "$r/$label"
 for entry in baseline probe asan; do
  status=0
  if [[ $entry == asan ]]; then
   (cd "$src" && "$trial_root/report_asan" "$command" "$hz") >"$r/$label/$entry.out" 2>"$r/$label/$entry.err" || status=$?
  else
   (cd "$src" && "$WINELOADER" "$winpackage/$entry.exe" "$command") >"$r/$label/$entry.out" 2>"$r/$label/$entry.err" || status=$?
  fi
  echo "$label $entry $status expected=$expected" >>"$r/results"
  [[ $status == "$expected" && ! -s "$r/$label/$entry.err" ]]
 done
 cmp "$r/$label/baseline.out" "$r/$label/probe.out"
 if [[ -f "$src/drawables.stdout" && $expected == 0 ]]; then cmp "$r/$label/probe.out" "$src/drawables.stdout"; fi
}
for archive in native previous-native exclusive-native; do
 run "$trial_root/$archive" --check-report 64 0 "$archive-window"
 run "$trial_root/$archive/exclusive" --check-exclusive 64 0 "$archive-exclusive"
 if [[ -d "$trial_root/$archive/exclusive/focus" ]]; then
  run "$trial_root/$archive/exclusive/focus" --check-focus 64 1 "$archive-focus"
 fi
done
good="$trial_root/evidence/wine/wm-accepted"
run "$good" --check-focus 60 0 wm-switch
run "$trial_root/evidence/wine/unassisted-accepted" --check-focus 60 1 no-transfer
run "$trial_root/evidence/wine/held-accepted" --check-focus 60 1 held-shift
negative() {
 local name=$1 file=$2 expr=$3
 local src="$trial_root/evidence/replay-inputs/$name"
 mkdir -p "$src"
 cp "$good"/{display-plan.bin,probe.stdout,app.stdout,app.stderr} "$src/"
 sed -i -e "$expr" "$src/$file"
 if cmp -s "$src/$file" "$good/$file"; then echo "ineffective edit: $name" >&2; exit 1; fi
 run "$src" --check-focus 60 1 "$name"
}
negative offset probe.stdout 's/regained_covers_output=1/regained_covers_output=0/'
negative wrong-destination probe.stdout '/away_sample=1/s/foreground=[0-9A-Fa-f]*/foreground=F00/'
negative lost-hold probe.stdout '/away_sample=1/d'
negative wrong-window probe.stdout '/phase=6 /s/hwnd=[0-9A-Fa-f]*/hwnd=F00/'
negative stale-colors probe.stdout '/fresh_desktop_colors=/s/=\([^,]*\),[^ ]*/=\1,\1/'
negative wrong-sdl-id app.stderr '/event=SDL_EVENT_WINDOW_FOCUS_LOST /s/windowid=2/windowid=9/'
negative no-gain app.stderr '/event=SDL_EVENT_WINDOW_FOCUS_GAINED /d'
negative no-close app.stderr '/event=SDL_EVENT_WINDOW_CLOSE_REQUESTED /d'
negative wrong-timing app.stdout 's/refresh_numerator=60/refresh_numerator=64/'
negative wrong-extent app.stdout 's/swapchain_width=800/swapchain_width=801/'
negative wrong-driver app.stdout 's/driver_id=10/driver_id=9/'
wc -l "$r/results"
