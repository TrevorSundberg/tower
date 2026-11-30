#!/usr/bin/env bash
# Run in a logged-in arm64 session with the sealed app, observer and GNU timeout.
set -Eeuo pipefail
if [[ $# -lt 3 || $# -gt 4 || $(uname -sm) != 'Darwin arm64' ]]; then
    echo "Usage on Apple silicon: $0 SEALED_APP OBSERVER NEW_REPORT [VERIFIED_LISTING]" >&2; exit 2
fi
app=$(cd "$1" && pwd)
observer=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
listing=
if [[ $# == 4 ]]; then listing=$(cd "$(dirname "$4")" && pwd)/$(basename "$4"); fi
bin="$app/Contents/MacOS/TowerVulkanWindow"
mkdir "$3"
cd "$3"
original=$PWD/original.plist
trap 'echo "failed at line $LINENO: $BASH_COMMAND" >&2' ERR
if compgen -e | grep -E '^(SDL_|MVK_CONFIG_|METAL_DEVICE_WRAPPER_TYPE$|VK_(DRIVER_FILES|ICD_FILENAMES|INSTANCE_LAYERS)$)'; then
    echo 'Inherited driver or SDL settings would change the qualification' >&2; exit 1
fi
export VK_LOADER_SEARCH_ONLY_IN_BUNDLE=1 VK_LOADER_DEBUG=driver SDL_EVENT_LOGGING=1
pid=
stop_child() {
    local status=0 i
    if [[ -z $pid ]]; then return 0; fi
    if kill -0 "$pid" 2>/dev/null; then
        echo "sending TERM to owned game pid $pid" >&2
        if ! kill -TERM "$pid" && kill -0 "$pid" 2>/dev/null; then echo "TERM delivery failed" >&2; fi
        for ((i=0; i<50; i++)); do
            if ! kill -0 "$pid" 2>/dev/null; then break; fi
            sleep .1
        done
        if kill -0 "$pid" 2>/dev/null; then
            echo "graceful quit timed out for pid $pid" >&2; kill -KILL "$pid"
        fi
    fi
    wait "$pid" || status=$?
    pid=
    echo "$status" >app.exit
}
check_original() {
    local i
    for ((i=0; i<10; i++)); do
        if "$observer" --check "$original"; then return 0; fi
        sleep .2
    done
    return 1
}
cleanup() {
    local status=$?
    trap - EXIT ERR
    stop_child || status=1
    if [[ -s $original ]]; then
        "$observer" --repair "$original" >cleanup.log 2>&1 || status=1
        cat cleanup.log
    fi
    exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
"$observer" --plan "$original" >offers.log
cat offers.log
read -r w h n d < <(sed -n 's/^request=//p' offers.log)
for value in "$w" "$h" "$n" "$d"; do [[ $value =~ ^[1-9][0-9]*$ ]]; done
if [[ -n $listing ]]; then grep -Fx -- "--exclusive $w $h $n $d" "$listing" >selected.txt; fi
"$observer" --check "$original" >before.log
mkdir rejected granted
cd rejected
# The positive and negative requests both go through the unmodified game CLI.
"$bin" --adapter 0 --exclusive 1 1 60000 1001 --frames 1 >app.stdout 2>app.stderr &
pid=$!
for ((i=0; i<150; i++)); do
    if ! kill -0 "$pid" 2>/dev/null; then break; fi
    sleep .1
done
if kill -0 "$pid" 2>/dev/null; then echo 'unavailable request hung' >&2; exit 1; fi
stop_child
check_original >after-rejection.log 2>&1
[[ $(cat app.exit) == 1 ]]
grep -Fx 'requested exclusive resolution and refresh unavailable' app.stdout
if grep -E '^(first frame presented|swapchain_width=)' app.stdout; then echo 'invalid request reached rendering' >&2; exit 1; fi

cd ../granted
echo "--adapter 0 --exclusive $w $h $n $d --push-colors 2643169 5941784" >arguments.txt
"$bin" --adapter 0 --exclusive "$w" "$h" "$n" "$d" --push-colors 2643169 5941784 >app.stdout 2>app.stderr &
pid=$!
for ((i=0; i<200; i++)); do
    if grep -Fxq 'first frame presented' app.stdout || ! kill -0 "$pid" 2>/dev/null; then break; fi
    sleep .1
done
if ! kill -0 "$pid" 2>/dev/null; then
    stop_child
    cat app.stdout app.stderr >&2
    echo "Selected timing process exited $(cat app.exit) before observation" >&2
    check_original >after-exit.log 2>&1
    exit 1
fi
grep -Fx 'first frame presented' app.stdout
observed=0
gtimeout -k 3s 60s "$observer" --live "$pid" "$w" "$h" "$n" "$d" >observer.log 2>&1 || observed=$?
echo "$observed" >observer.exit
changed=0
if grep -Fxq 'coverage=alternative-SDL-timing' ../offers.log; then
    "$observer" --changed "$original" >during.log || changed=$?
else
    grep -Fx 'coverage=only-original-SDL-timing' ../offers.log
fi
if ! kill -0 "$pid" 2>/dev/null; then echo "game exited before requested close" >&2; exit 1; fi
stop_child
check_original >after-close.log 2>&1
cat observer.log
[[ $(cat app.exit) == 0 && $observed == 0 && $changed == 0 ]]
grep -F 'SDL EVENT: SDL_EVENT_QUIT ' app.stderr
for field in "display_width=$w" "display_height=$h" "refresh_numerator=$n" "refresh_denominator=$d" effective_window_mode=3; do
    [[ $(grep "^${field%=*}=" app.stdout | sort -u) == "$field" ]]
done
grep -Fx cocoa app.stdout
grep -Ex 'VK_(EXT_metal|MVK_macos)_surface' app.stdout
grep -Fx 'physical_device_index=0' app.stdout
grep -Fx 'driver_id=14' app.stdout
grep -Ex 'device_uuid=[[:xdigit:]]{32}' app.stdout
grep -Fx '3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7' app.stdout
grep -Fx '419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70' app.stdout
codesign --verify --deep --strict "$app"
profile=$(sed -n 's/^exclusive-latest\.png PNG_ICC_SHA256=[0-9a-f]* reference_ICC_SHA256=\([0-9a-f]*\)$/\1/p' observer.log | sort -u)
[[ $profile =~ ^[0-9a-f]{64}$ ]]
"$observer" --sample exclusive-2854e1.png "$profile" 2643169 >replay-orange.log
"$observer" --sample exclusive-5aaa18.png "$profile" 5941784 >replay-green.log
status=0
"$observer" --sample exclusive-2854e1.png "$profile" 5941784 >wrong-color.log 2>&1 || status=$?
[[ $status == 1 ]]
grep -Fx 'PNG phase-color=FAIL' wrong-color.log
status=0
wrong_profile=$(shasum -a 256 "$bin" | cut -d' ' -f1)
"$observer" --sample exclusive-2854e1.png "$wrong_profile" 2643169 >wrong-profile.log 2>&1 || status=$?
[[ $status == 1 ]]
grep -Fx 'missing or mismatched capture ICC profile' wrong-profile.log
