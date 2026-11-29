#!/usr/bin/env bash
# One sealed game process, one observer and a fresh output directory.
set -euo pipefail
if [[ $# != 3 || $(uname -sm) != 'Darwin arm64' ]]; then
    echo 'Usage on Apple silicon: check_minimize.sh SEALED_APP OBSERVER NEW_DIRECTORY' >&2
    exit 2
fi
app=$(cd "$1" && pwd)
observer=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
mkdir "$3"
cd "$3"
if compgen -e | grep -E '^(MVK_CONFIG_|METAL_DEVICE_WRAPPER_TYPE$|VK_(DRIVER_FILES|ICD_FILENAMES|INSTANCE_LAYERS)$)'; then
    echo 'Remove inherited driver overrides before the minimize check' >&2; exit 1
fi
bin="$app/Contents/MacOS/TowerVulkanWindow"
shasum -a 256 "$bin" "$app/Contents/Frameworks/libMoltenVK.dylib" >binaries.sha256
(cd "$app/Contents/Resources" && shasum -a 256 -c -) >scene.log <<'SCENE'
3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7  triangle.spv
419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70  color_regions_push.spv
SCENE
# Driver entry logging only. The game's arguments and signed bytes match the V run.
MVK_CONFIG_TRACE_VULKAN_CALLS=1 VK_LOADER_SEARCH_ONLY_IN_BUNDLE=1 VK_LOADER_DEBUG=driver SDL_EVENT_LOGGING=1 \
    "$bin" --adapter 0 --push-colors 2643169 5941784 >app.stdout 2>app.stderr &
pid=$!
stop_game() {
    local status=0
    if kill -0 "$pid" 2>/dev/null; then
        kill -TERM "$pid"
        for ((i=0; i<50; i++)); do
            if ! kill -0 "$pid" 2>/dev/null; then break; fi
            sleep .1
        done
        if kill -0 "$pid" 2>/dev/null; then echo 'Quit timed out; killing the game' >&2; kill -KILL "$pid"; fi
    fi
    wait "$pid" || status=$?
    echo "$status" >app.exit
}
trap stop_game EXIT
for ((i=0; i<150; i++)); do
    if grep -Fxq 'first frame presented' app.stdout || ! kill -0 "$pid" 2>/dev/null; then break; fi
    sleep .1
done
status=0
gtimeout -k 3s 120s "$observer" "$pid" 0 >observer.log 2>&1 || status=$?
echo "$status" >observer.exit
stop_game
trap - EXIT
cat observer.log
drained=0
"$observer" --returns app.stderr >drained.log 2>&1 || drained=$?
cat drained.log
codesign --verify --deep --strict "$app"
grep -Fx cocoa app.stdout
grep -Ex 'VK_(EXT_metal|MVK_macos)_surface' app.stdout
grep -Fx 'physical_device_index=0' app.stdout
grep -Fx 'driver_id=14' app.stdout
grep -Ex 'device_uuid=[[:xdigit:]]{32}' app.stdout
grep -Fx '3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7' app.stdout
grep -Fx '419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70' app.stdout
[[ $(cat app.exit) == 0 && $status == 0 && $drained == 0 ]]
# Replay the restored capture through the shared PNG refusal controls.
profile=$(sed -n 's/^restored-latest\.png PNG_ICC_SHA256=[0-9a-f]* reference_ICC_SHA256=\([0-9a-f]*\)$/\1/p' observer.log | sort -u)
[[ $profile =~ ^[0-9a-f]{64}$ ]]
orange=restored-2854e1.png
"$observer" --sample "$orange" "$profile" 2643169 >positive.log 2>&1
reject_sample() {
    local log=$1 reason=$2 wanted_profile=$3 color=$4 status=0
    "$observer" --sample "$orange" "$wanted_profile" "$color" >"$log" 2>&1 || status=$?
    cat "$log"
    [[ $status == 1 ]] && grep -F "$reason" "$log"
}
reject_sample wrong-color.log 'PNG phase-color=FAIL' "$profile" 5941784
reject_sample wrong-profile.log 'missing or mismatched capture ICC profile' "$(shasum -a 256 "$bin" | cut -d" " -f1)" 2643169
