#!/usr/bin/env bash
set -euo pipefail
q=$PWD/.qual
out=$q/report/${1:?new report name}
mkdir "$out"
export WINEPREFIX="$q/prefix" WINEARCH=win64 WINEDEBUG=fixme-all
export WINEDLLPATH="$q/wine/usr/lib/x86_64-linux-gnu/wine" WINESERVER="$q/wine/usr/lib/wine/wineserver64"
export WINELOADER="$q/wine/usr/lib/wine/wine64" LD_LIBRARY_PATH="$q/wine/usr/lib/x86_64-linux-gnu"
export VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json SDL_VIDEO_DRIVER=windows
export DISPLAY=:175 XAUTHORITY="$q/xauth"
test ! -e /tmp/.X11-unix/X175
cd "$out"
touch "$XAUTHORITY"
xauth add "$DISPLAY" . "$(mcookie)"
Xtigervnc "$DISPLAY" -geometry 1440x900 -depth 24 -rfbport -1 -rfbunixpath rfb.sock -rfbunixmode 0600 -localhost -SecurityTypes None -nolisten tcp -auth "$XAUTHORITY" >vnc.log 2>&1 & xp=$!
wm= app=
cleanup() {
    rc=$?
    if [[ -n $app ]]; then kill "$app" 2>/dev/null || :; wait "$app" || echo "game stopped $?" >>status; fi
    "$WINESERVER" -k || echo "server stop $?" >>status
    "$WINESERVER" -w
    if [[ -n $wm ]]; then kill "$wm"; wait "$wm" || echo "openbox stopped $?" >>status; fi
    kill "$xp" 2>/dev/null || :; wait "$xp" || echo "Xvnc stopped $?" >>status
    echo "harness_exit=$rc" >>status
    exit "$rc"
}
trap cleanup EXIT
for i in {1..100}; do xdpyinfo >/dev/null 2>&1 && break; sleep .1; done
xdpyinfo >xdisplay
openbox >openbox.log 2>&1 & wm=$!
mkdir -p "$WINEPREFIX"
"$WINESERVER" -p600
run() {
    local name=$1 expected=$2 rc=0
    shift 2
    echo "$name: $*" >>commands
    timeout 100 "$WINELOADER" "$@" >"$name.stdout" 2>"$name.stderr" || rc=$?
    echo "$name exit=$rc expected=$expected" >>status
    [[ $rc == "$expected" ]]
}
run init 0 cmd /c ver
old="$q/prior/windows/frame_probe.exe"
probe="$q/merged/window_probe.exe"
run baseline 0 "$probe" --outputs
for cpus in 2 2-5; do
  for sample in {0..5}; do
    arms=(prior current selected)
    if ((sample % 2)); then arms=(selected current prior); fi
    for arm in "${arms[@]}"; do
      program=$probe; args=(--plan)
      if [[ $arm == prior ]]; then program=$old; fi
      if [[ $arm == selected ]]; then args=(--plan-display 1); fi
      label="$cpus-$sample-$arm"
      /usr/bin/time -o "$label.time" -f '%e %U %S %M' taskset -c "$cpus" "$WINELOADER" "$program" "${args[@]}" > "$label.stdout" 2> "$label.stderr"
      tr -d '\r' <"$label.stdout" | rg -v '^output_id=|^sdl_hmonitor=' > "$label.timing"
      cmp "$label.timing" 2-0-prior.timing
      echo "$label $(cat "$label.time")" >>profile.txt
    done
  done
done
