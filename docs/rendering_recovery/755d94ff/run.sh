#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$W/evidence"
tag=$1
mkdir "$tag"
exec >"$tag/launch.log" 2>&1
set -x
export XDG_DATA_DIRS=$modern/usr/share:/usr/local/share:/usr/share
env WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=2 WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=${RENDERER:-gles2} WLR_RENDER_DRM_DEVICE=/dev/dri/renderD129 "$mlib/ld-linux-x86-64.so.2" --library-path "$mlib:$LD_LIBRARY_PATH" "$modern/usr/bin/sway" --unsupported-gpu -d -c "$PWD/sway.conf" >"$tag/sway.log" 2>&1 &
spid=$!
cleanup(){
 set +e
 if [[ -v cpid ]]; then kill "$cpid"; wait "$cpid"; fi
 kill "$spid"; wait "$spid"
}
trap cleanup EXIT
for i in {1..50}; do if compgen -G "$XDG_RUNTIME_DIR/sway-ipc.*.sock" >/dev/null; then break; fi; kill -0 "$spid"; sleep .1; done
sock=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock)
export SWAYSOCK=${sock[0]}
way=("$XDG_RUNTIME_DIR"/wayland-*)
export WAYLAND_DISPLAY=$(basename "${way[0]}")
for pattern in 'Creating GLES2 renderer' 'EGL vendor: NVIDIA' 'Created GBM allocator with backend nvidia' 'Using DRM node /dev/dri/renderD129'; do grep -F "$pattern" "$tag/sway.log"; done
swaymsg -r -t get_outputs >"$tag/outputs-start.json"
swaymsg -r 'workspace 1'
swaymsg -r 'seat seat0 cursor set 1450 900'
export CHROME=$W/book/usr/lib/chromium/chromium
profile=$(mktemp -d "$W/profile.XXXXXX")
if [[ ${BROWSER:-testing} == bookworm ]]; then CHROME=$W/book/usr/lib/chromium/chromium; export LD_LIBRARY_PATH=$W/book/usr/lib/x86_64-linux-gnu:$W/book/usr/lib/x86_64-linux-gnu/pulseaudio:$LD_LIBRARY_PATH; fi
mode=(--use-angle=gl)
if [[ ${ANGLE:-gl} == vulkan ]]; then mode=(--use-angle=vulkan --enable-features=Vulkan --disable-vulkan-surface); fi
if [[ ${ANGLE:-gl} == prior-vulkan ]]; then mode=(--use-angle=vulkan --enable-features=Vulkan,DefaultANGLEVulkan,VulkanFromANGLE --disable-vulkan-surface); fi
"$CHROME" --no-first-run --no-default-browser-check --disable-background-networking --disable-component-update --disable-sync --disable-extensions --no-sandbox --disable-dev-shm-usage --ozone-platform=wayland --window-size=1060,820 --remote-debugging-port=0 --remote-debugging-address=127.0.0.1 --user-data-dir="$profile" --enable-unsafe-webgpu --enable-webgpu-developer-features --ignore-gpu-blocklist "${mode[@]}" about:blank >"$tag/chromium.log" 2>&1 &
cpid=$!
for i in {1..100}; do [[ -s "$profile/DevToolsActivePort" ]] && break; kill -0 "$cpid"; sleep .1; done
node browser.cjs "$tag" "$(head -1 "$profile/DevToolsActivePort")" "$cpid" "${URL:-https://tower-lang.org/shader_vertex_color/}" >"$tag/client.log" 2>&1
