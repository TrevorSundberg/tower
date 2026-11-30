#!/bin/bash
set -u
source .trial/env
export WINEDLLOVERRIDES='vulkan-1=n'
observer="$winpackage\probe.exe"
out="$trial_root/evidence/wine/$1"
mkdir "$out" || exit 1
cp "$trial_root/evidence/wine/display-plan.bin" "$out/"
cd "$out" || exit 1
/usr/bin/time -o probe.time -f 'wall=%e user=%U sys=%S peak_kib=%M' "$WINELOADER" "$observer" --focus >probe.stdout 2>probe.stderr & observer_pid=$!
for i in {1..300}; do [[ -f focus.ready ]] && break; kill -0 "$observer_pid" || break; sleep .05; done
if [[ ! -f focus.ready ]]; then wait "$observer_pid"; echo probe_exit=$? >status; exit 1; fi
( cd "$trial_root/package" && exec /usr/bin/time -o "$out/app.time" -f 'wall=%e user=%U sys=%S peak_kib=%M' "$WINELOADER" cmd /c console.cmd --adapter 0 --frames 12000 --exclusive 800 600 60 1 ) >app.stdout 2>app.stderr & app_pid=$!
for i in {1..60}; do
 "$WINELOADER" winedbg --command 'info proc' > processes 2>debug.stderr
 hex=$(awk '/tower_vulkan_window.exe/ {print $1; exit}' processes)
 [[ -n "$hex" ]] && break
 sleep .05
done
if [[ -n "$hex" ]]; then
 echo "$((16#$hex))" >game.pid.tmp && mv game.pid.tmp game.pid
fi
wait "$observer_pid"; probe_status=$?
echo "probe_exit=$probe_status" >status
if (( probe_status != 0 )) && [[ -n "$hex" ]]; then "$WINELOADER" taskkill /pid "$((16#$hex))" >close.stdout 2>close.stderr; echo "close_exit=$?" >>status; fi
wait "$app_pid"; echo "app_exit=$?" >>status
for action in after cleanup after check-focus; do
 "$WINELOADER" "$observer" "--$action" >>"$action.stdout" 2>>"$action.stderr"; echo "${action}_exit=$?" >>status
done
cat status
