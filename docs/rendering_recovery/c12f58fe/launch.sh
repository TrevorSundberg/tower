#!/bin/bash
set -euo pipefail
source env.sh
platform=$1 tag=$2 mode=$3
shift 3
out=$d/raw/$tag
mkdir "$out"
profile=$(mktemp -d "$d/run/chrome.XXXXXX")
if [[ $platform = wayland ]]; then
 unset DISPLAY
 sock=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock)
 export SWAYSOCK=${sock[0]} WAYLAND_DISPLAY=wayland-1 WAYLAND_DEBUG=client
 swaymsg -r 'workspace 1' >"$out/workspace" 2>"$out/ipc.log"
else
 unset WAYLAND_DISPLAY
 export DISPLAY=:123
fi
export XDG_SESSION_TYPE=$platform
flags=(--no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-extensions --no-sandbox --disable-dev-shm-usage "--ozone-platform=$platform" --window-size=1060,820 --remote-debugging-port=0 --remote-debugging-address=127.0.0.1 "--user-data-dir=$profile" "$@")
printf '%s\n' "${flags[@]}" >"$out/flags"
"$d/sys/usr/lib/chromium/chromium" "${flags[@]}" about:blank >"$out/stdout" 2>"$out/browser.log" &
pid=$!
trap 'kill "$pid" 2>/dev/null || :; wait "$pid" || :;' EXIT
for i in {1..120}; do test -s "$profile/DevToolsActivePort" && break; kill -0 "$pid"; sleep .1; done
unset WAYLAND_DEBUG
port=$(head -1 "$profile/DevToolsActivePort")
for i in {1..100}; do curl -fsS "http://127.0.0.1:$port/json/version" -o /dev/null 2>>"$out/readiness.log" && break; kill -0 "$pid"; sleep .1; done
node harness.mjs "$mode" "$out" "$(head -1 "$profile/DevToolsActivePort")" "$pid" "$platform" >"$out/run.jsonl" 2>"$out/error"
