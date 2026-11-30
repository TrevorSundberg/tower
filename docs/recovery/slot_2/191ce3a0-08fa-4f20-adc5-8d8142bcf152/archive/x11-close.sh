set -eu
source .local-check/record/env.sh
export DISPLAY=:193 SDL_VIDEO_DRIVER=x11
xauth -f "$XAUTHORITY" add "$DISPLAY" . "$(mcookie)"
Xvnc "$DISPLAY" -geometry 1280x800 -depth 24 -rfbport -1 -UseIPv4=0 -UseIPv6=0 -nolisten tcp -auth "$XAUTHORITY" >"$r/x193.log" 2>&1 & xp=$!
trap 'kill "$xp" 2>/dev/null || :; wait "$xp" || :' EXIT
for i in {1..60}; do if xdpyinfo >/dev/null 2>&1; then break; fi; sleep .05; done
openbox >"$r/openbox.log" 2>&1 & wm=$!
for i in {1..60}; do if xprop -root _NET_SUPPORTING_WM_CHECK | rg -q 'window id'; then break; fi; sleep .05; done
for exe in pre final; do
 out="$r/x11-close-$exe"; mkdir "$out"
 SDL_EVENT_LOGGING=2 timeout -k 2 10 "$d/$exe" --adapter 0 --frames 700 > "$out/stdout" 2> "$out/stderr" & job=$!
 for i in {1..60}; do if rg -q 'first frame presented' "$out/stdout"; then break; fi; sleep .05; done
 rg -F 'first frame presented' "$out/stdout"
 win=$(xdotool search --class "$exe" | tail -1); xdotool windowactivate --sync "$win" key Alt_L+F4
 status=0; wait "$job" || status=$?; echo "$status" >"$out/exit"
 rg -F 'SDL_EVENT_WINDOW_CLOSE_REQUESTED ' "$out/stderr"; test "$status" -eq 0
done
kill "$wm"; wait "$wm"
