#!/bin/bash
set -euo pipefail
mode=$1 scale=$2
out=$PWD/.density/out/$mode-$scale
mkdir -p "$out"
profile=$(mktemp -d "$PWD/.density/run/profile.XXXXXX")
flags=(--no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-extensions --no-sandbox --disable-dev-shm-usage --ozone-platform=x11 --window-size=1060,820 --remote-debugging-port=0 --remote-debugging-address=127.0.0.1 "--user-data-dir=$profile")
if [[ $mode != defaults ]]; then flags+=(--enable-unsafe-webgpu --enable-webgpu-developer-features --ignore-gpu-blocklist --enable-features=Vulkan --disable-vulkan-surface --use-angle=vulkan "--force-device-scale-factor=$scale"); fi
printf '%s\n' "${flags[@]}" > "$out/flags.txt"
"$CHROMIUM" "${flags[@]}" about:blank >"$out/chromium.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; wait "$pid" || true; rm -rf "$profile"' EXIT
for _ in {1..100}; do test -s "$profile/DevToolsActivePort" && break; kill -0 "$pid" || exit 1; sleep .1; done
node .density/out/window.mjs "$mode" "$scale" "$out" "$(head -1 "$profile/DevToolsActivePort")" >"$out/run.jsonl" 2>"$out/run.err"
