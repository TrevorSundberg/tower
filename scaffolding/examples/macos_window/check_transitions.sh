#!/usr/bin/env bash
# Run once per floating style, in a fresh directory, on native macOS.
set -euo pipefail
if [[ $# -lt 4 || $# -gt 5 || $(uname -sm) != 'Darwin arm64' ]]; then
    echo 'Usage on Apple silicon: check_transitions.sh APP OBSERVER decorated|borderless NEW_REPORT [--geometry-cycles]' >&2
    exit 2
fi
if [[ $# == 5 && $5 != --geometry-cycles ]]; then echo "Unknown window check: $5" >&2; exit 2; fi
app=$(cd "$1" && pwd)
observer=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
args=(--adapter 0 --push-colors 2643169 5941784)
case "$3" in
    decorated) mode=0 ;;
    borderless) mode=1; args+=(--undecorated) ;;
    *) echo "Unknown floating style: $3" >&2; exit 2 ;;
esac
mkdir "$4"
cd "$4"
set -x
trap 'echo "Failed at line $LINENO: $BASH_COMMAND" >&2' ERR
if compgen -e | grep -E '^(MVK_CONFIG_|METAL_DEVICE_WRAPPER_TYPE$|VK_(DRIVER_FILES|ICD_FILENAMES|INSTANCE_LAYERS)$)'; then
    echo 'Inherited driver overrides present. This run requires ARM defaults.' >&2; exit 1
fi
bin="$app/Contents/MacOS/TowerVulkanWindow"
resources="$app/Contents/Resources"
shasum -a 256 "$resources"/{triangle,color_regions_push}.spv >modules.sha256
grep -F '3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7 ' modules.sha256
grep -F '419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70 ' modules.sha256
VK_LOADER_SEARCH_ONLY_IN_BUNDLE=1 VK_LOADER_DEBUG=driver SDL_EVENT_LOGGING=1 \
    "$bin" "${args[@]}" >app.stdout 2>app.stderr &
pid=$!
# SDL installs a TERM handler that queues its ordinary quit event. Reap the
# actual app even if the observer fails or a window server call stalls.
stop_game() {
    if kill -0 "$pid" 2>/dev/null; then kill -TERM "$pid" || :; fi
    for ((i=0; i<50; i++)); do
        if ! kill -0 "$pid" 2>/dev/null; then break; fi
        sleep .1
    done
    if kill -0 "$pid" 2>/dev/null; then echo 'Game ignored TERM; sending KILL' >&2; kill -KILL "$pid"; fi
    local status=0
    wait "$pid" || status=$?
    echo "$status" >app.exit
}
trap stop_game EXIT
# Wait for video initialization before requesting foreground activation.
for ((i=0; i<150; i++)); do
    if grep -Fxq 'first frame presented' app.stdout || ! kill -0 "$pid" 2>/dev/null; then break; fi
    sleep .1
done
result=0
gtimeout -k 3s 120s "$observer" "$pid" "$mode" >observer.log 2>&1 || result=$?
echo "$result" >observer.exit
stop_game
trap - EXIT
cat observer.log
codesign --verify --deep --strict "$app"
test "$(cat app.exit)" = 0
grep -Fx cocoa app.stdout
grep -Ex 'VK_(EXT_metal|MVK_macos)_surface' app.stdout
grep -Fx 'physical_device_index=0' app.stdout
grep -Fx 'driver_id=14' app.stdout
grep -Ex 'device_uuid=[[:xdigit:]]{32}' app.stdout
while read -r digest path; do grep -Fx "$digest" app.stdout; done <modules.sha256
if [[ ${5:-} == --geometry-cycles ]]; then
    grep -Fx 'floating geometry cycles passed' observer.log
else
    receipt=0
    "$observer" --returns app.stderr >returns-after-exit.log 2>&1 || receipt=$?
    cat returns-after-exit.log
    test "$receipt" = 0
fi
test "$result" = 0
