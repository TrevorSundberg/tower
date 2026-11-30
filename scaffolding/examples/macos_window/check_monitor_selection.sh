#!/usr/bin/env bash
# Called after the sealed app's listing matches the independent Cocoa reader.
set -Eeuo pipefail
if [[ $# != 4 || $(uname -sm) != 'Darwin arm64' ]]; then
    echo "Usage on Apple silicon: $0 BINARY OBSERVER VERIFIED_LISTING NEW_REPORT" >&2; exit 2
fi
bin=$1 observer=$2 listing=$3
mkdir "$4"
cd "$4"
report=$PWD
original=$report/original.plist
if compgen -e | grep -E '^(SDL_|MVK_CONFIG_|METAL_DEVICE_WRAPPER_TYPE$|VK_(DRIVER_FILES|ICD_FILENAMES|INSTANCE_LAYERS)$)'; then
    echo 'Inherited driver settings would affect the qualification' >&2; exit 1
fi
export VK_LOADER_SEARCH_ONLY_IN_BUNDLE=1 VK_LOADER_DEBUG=driver SDL_EVENT_LOGGING=1
"$observer" --save-desktop "$original"
"$observer" --monitor-plan >plan.log
field() { sed -n "s/^$1=//p" "$2"; }
diff -u <(field display_id "$listing") <(sed -n 's/^screen sdl=\([0-9]*\) cg=.*/\1/p' plan.log)
selected=$(field selected_sdl plan.log)
missing=4294967295
while grep -Fxq "display_id=$missing" "$listing"; do ((missing--)); done
read -r w h n d < <(sed -n 's/^selected_offer //p' plan.log)
# Match an offer only in the requested display's section.
rows() { awk -v id="$1" -v tag="$2" '/^display_id=/{active=($0=="display_id=" id)} active && $1==tag {print $2,$3,$4,$5}' "$listing"; }
rows "$selected" --exclusive | grep -Fx "$w $h $n $d"

check_original() {
    local i
    for ((i=0; i<15; i++)); do
        if "$observer" --check-desktop "$original"; then return 0; fi
        sleep .2
    done
    return 1
}

# Every launch has its own streams, exit and restoration observation.
run_case() {
    pid=
    local label=$1 rc=0 i mode=2 id timing cg
    local -a args=(--adapter 0)
    mkdir "$label"
    cd "$label"
    trap 'echo "failed at line $LINENO: $BASH_COMMAND" >&2' ERR
    trap 'finish_case $?' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM HUP
    "$observer" --check-desktop "$original" >before.log
    case $label in
        missing) args+=(--display "$missing" --desktop --frames 1) ;;
        default) mode=0 ;;
        desktop) args+=(--display "$selected" --desktop) ;;
        exclusive) args+=(--display "$selected" --exclusive "$w" "$h" "$n" "$d"); mode=3 ;;
    esac
    if [[ $label != missing ]]; then args+=(--frames 600 --push-colors 2643169 5941784); fi
    printf '%s\n' "${args[@]}" >argv.txt
    "$bin" "${args[@]}" >app.stdout 2>app.stderr &
    pid=$!
    for ((i=0; i<300; i++)); do
        if ! kill -0 "$pid" 2>/dev/null || grep -Fxq 'first frame presented' app.stdout; then break; fi
        sleep .1
    done
    if [[ $label == missing ]]; then
        ! kill -0 "$pid" 2>/dev/null || { echo 'missing display reached rendering or hung' >&2; return 1; }
        wait "$pid" || rc=$?
        pid=
        echo "$rc" >app.exit
        [[ $rc == 1 ]]
        grep -Fx "requested_display_id=$missing" app.stdout
        grep -Fx 'requested display ID unavailable' app.stdout
        if grep -E '^(swapchain_width=|first frame presented|presented_frames=)' app.stdout; then return 1; fi
        return 0
    fi
    grep -Fx 'first frame presented' app.stdout
    id=$(field swapchain_display app.stdout | tail -1)
    if [[ $label != default ]]; then
        [[ $id == "$selected" && $(field requested_display_id app.stdout) == "$selected" ]]
        [[ $(field display_id app.stdout | sort -u) == "$selected" ]]
    elif grep -q '^requested_display_id=' app.stdout; then
        echo 'default launch unexpectedly reported a selection' >&2; return 1
    fi
    cg=$(sed -n "s/^screen sdl=$id cg=\([0-9][0-9]*\) .*/\1/p" "$report/plan.log")
    [[ $cg =~ ^[1-9][0-9]*$ ]]
    timing=$(rows "$id" desktop)
    if [[ $label == exclusive ]]; then timing="$w $h $n $d"; fi
    local width height numerator denominator
    read -r width height numerator denominator <<<"$timing"
    [[ $(field display_width app.stdout | tail -1) == "$width" && $(field display_height app.stdout | tail -1) == "$height" ]]
    [[ $(field refresh_numerator app.stdout | tail -1) == "$numerator" && $(field refresh_denominator app.stdout | tail -1) == "$denominator" ]]
    if [[ $label != default ]]; then
        [[ $(field logical_width app.stdout | tail -1) == "$width" && $(field logical_height app.stdout | tail -1) == "$height" ]]
        [[ $(field drawable_width app.stdout | tail -1) == "$(field swapchain_width app.stdout | tail -1)" ]]
        [[ $(field drawable_height app.stdout | tail -1) == "$(field swapchain_height app.stdout | tail -1)" ]]
    fi
    gtimeout -k 3s 60s "$observer" --monitor-live "$pid" "$cg" "$mode" "$width" "$height" "$numerator" "$denominator" >observer.log 2>&1
    if [[ $label != exclusive ]]; then "$observer" --check-desktop "$original" >during.log; fi
    for ((i=0; i<900; i++)); do
        if ! kill -0 "$pid" 2>/dev/null; then break; fi
        sleep .1
    done
    if kill -0 "$pid" 2>/dev/null; then echo 'bounded game timed out' >&2; return 1; fi
    wait "$pid" || rc=$?
    pid=
    echo "$rc" >app.exit
    [[ $rc == 0 ]]
    grep -Fx 'presented_frames=600' app.stdout
    grep -Fx cocoa app.stdout
    grep -Fx physical_device_index=0 app.stdout
    grep -Fx driver_id=14 app.stdout
    grep -Ex 'device_uuid=[[:xdigit:]]{32}' app.stdout
}

finish_case() {
    local status=$1 i child=0
    trap - EXIT
    if [[ -n ${pid:-} ]]; then
        if kill -0 "$pid" 2>/dev/null; then
            kill -TERM "$pid" || echo "TERM delivery failed for $pid" >&2
            for ((i=0; i<50; i++)); do kill -0 "$pid" 2>/dev/null || break; sleep .1; done
            if kill -0 "$pid" 2>/dev/null; then kill -KILL "$pid"; fi
        fi
        wait "$pid" || child=$?
        echo "$child" >app.exit
    fi
    if ! check_original >after.log 2>&1; then
        "$observer" --repair-desktop "$original" >repair.log 2>&1 || cat repair.log >&2
        status=1
    fi
    exit "$status"
}

failed=0
for label in missing default desktop exclusive; do
    set +e
    (set -e; run_case "$label"; finish_case 0) >"$label.log" 2>&1
    status=$?
    set -e
    echo "$status" >"$label.exit"
    if (( status )); then cat "$label.log" >&2; failed=1; fi
    "$observer" --check-desktop "$original" >>restoration.log
done
exit "$failed"
