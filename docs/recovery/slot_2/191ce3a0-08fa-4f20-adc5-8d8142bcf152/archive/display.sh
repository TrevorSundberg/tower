set -eu
source .local-check/record/env.sh
mkdir -p -m 700 "$d/run"
touch "$XAUTHORITY"
xauth -f "$XAUTHORITY" add "$DISPLAY" . "$(mcookie)"
Xvnc "$DISPLAY" -geometry 1280x800 -depth 24 -rfbport -1 -UseIPv4=0 -UseIPv6=0 -nolisten tcp -auth "$XAUTHORITY" >"$r/merged-xvnc.log" 2>&1 & xp=$!
echo "$xp" >"$d/xpid"
trap 'kill "$xp" 2>/dev/null || :; wait "$xp" || :' EXIT
source "$r/env.sh"
for i in {1..50}; do if xdpyinfo >/dev/null 2>&1; then break; fi; sleep .1; done
bash "$r/weston.sh" >"$r/merged-weston.log" 2>&1 & wp=$!; echo "$wp" >"$d/wpid"
trap 'kill "$wp" "$xp" 2>/dev/null || :; wait "$wp" || :; wait "$xp" || :' EXIT
for i in {1..60}; do if weston-debug scene-graph > "$r/merged-ready.scene" 2>/dev/null && rg -q 'panel for output' "$r/merged-ready.scene"; then break; fi; sleep .05; done
for mode in decor close bounded x11; do bash "$r/trial.sh" merged "$mode" merged-"$mode"; done
kill "$wp"; wait "$wp"
kill "$xp"; wait "$xp"
trap - EXIT
