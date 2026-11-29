#!/usr/bin/env bash
# Run on the receiving Mac, with the sealed app and a new sibling report directory.
set -euo pipefail
mode=${5:---generated-draw}
if [[ $# -lt 4 || $# -gt 5 || ! $2 =~ ^(arm64|x86_64)$ || ! $3 =~ ^(0|[1-9][0-9]{0,8})$ ||
      ! $mode =~ ^--(generated-draw|generated-draw-shared-fence|staging-quiet-tag|staging-split-quiet-tag|trace-shared-fence|trace-split-fence|staging-host-only|trace-reused-staging|trace-fresh-staging)$ ]]; then
    echo "Usage: $0 APP EXPECTED_ARCH ADAPTER NEW_REPORT_DIRECTORY [--generated-draw|--generated-draw-shared-fence|--staging-quiet-tag|--staging-split-quiet-tag|--trace-shared-fence|--trace-split-fence|--staging-host-only|--trace-reused-staging|--trace-fresh-staging]" >&2
    exit 2
fi
app=$(cd "$1" && pwd -P)
arch=$2
adapter=$3
# Resolve the parent before creating anything inside a sealed bundle.
parent=$(cd "$(dirname "$4")" && pwd -P)
[[ "$parent/" != "$app/"* ]] || { echo "Report must be outside the app" >&2; exit 2; }
mkdir "$4"
cd "$4"
bin="$app/Contents/MacOS/TowerVulkanWindow"
frameworks="$app/Contents/Frameworks"
manifest="$app/Contents/Resources/vulkan/icd.d/MoltenVK_icd.json"

# Retain independent Apple tool results even if the host cannot run the draw.
failed=0
probe() {
    local status=0
    printf '%q ' "$@"
    printf '\n'
    "$@" || status=$?
    echo "exit $status"
    if (( status != 0 )); then failed=1; fi
}
[[ $(uname -s) == Darwin && $(uname -m) == "$arch" ]] || {
    uname -sm >&2; echo "Expected Darwin $arch" >&2; exit 1;
}
{
    probe sw_vers
    probe uname -smr
    probe system_profiler SPDisplaysDataType
    probe codesign --verify --deep --strict --verbose=2 "$app"
    for image in "$bin" "$frameworks/SDL3.framework/SDL3" "$frameworks/libvulkan.1.dylib" "$frameworks/libMoltenVK.dylib"; do
        probe lipo -archs "$image"
        probe lipo "$image" -verify_arch x86_64 arm64
        probe codesign --verify --all-architectures --strict --verbose=2 "$image"
        probe otool -arch all -L "$image"
    done
    probe cat "$manifest"
} >apple-tools.log 2>&1

# gtimeout (GNU coreutils) bounds a stuck acquire and escalates after TERM.
# Launch directly so the app inherits dyld diagnostics through the timeout.
status=0
printf '%s\n' "$mode --adapter $adapter" >app.args
touch direct.started
VK_LOADER_SEARCH_ONLY_IN_BUNDLE=1 VK_LOADER_DEBUG=driver DYLD_PRINT_LIBRARIES=1 \
    gtimeout -k 5s "${TOWER_MAC_DRAW_TIMEOUT:-120s}" "$bin" "$mode" --adapter "$adapter" >app.stdout 2>app.stderr || status=$?
echo "$status" >app.exit
if [[ -f frames.bin ]]; then
    wc -c <frames.bin >capture.bytes
    shasum -a 256 frames.bin | tee capture.sha256
fi
probe codesign --verify --deep --strict --verbose=2 "$app" >>apple-tools.log 2>&1
if (( status != 0 )); then
    if [[ $arch == x86_64 && $status == 134 && $mode == --generated-draw && -z ${MVK_CONFIG_USE_METAL_ARGUMENT_BUFFERS+x} ]]; then
        # The timeout parent can re-raise the child's signal. Debug the executable itself.
        mkdir debugger
        (
            cd debugger || exit 1
            debug_status=0
            gtimeout -k 5s 90s xcrun lldb --batch --no-lldbinit \
                -o 'settings set target.disable-aslr false' \
                -o 'settings set target.env-vars VK_LOADER_SEARCH_ONLY_IN_BUNDLE=1 VK_LOADER_DEBUG=driver DYLD_PRINT_LIBRARIES=1' \
                -o 'breakpoint set --name abort' \
                -o 'process launch -o app.stdout -e app.stderr' \
                -o 'thread backtrace all' -o 'image list -o -f' \
                -k 'thread backtrace all' -k 'image list -o -f' \
                -- "$bin" "$mode" --adapter "$adapter" >lldb.log 2>&1 || debug_status=$?
            echo "$debug_status" >lldb.exit
            if ! grep -Eq 'frame #1:' lldb.log; then
                echo "No caller frame in LLDB transcript (debugger exit $debug_status)" >&2
            fi
            for dir in "$HOME/Library/Logs/DiagnosticReports" /Library/Logs/DiagnosticReports; do
                if [[ -d $dir ]]; then
                    find "$dir" -type f \( -name 'TowerVulkanWindow*.ips' -o -name 'TowerVulkanWindow*.crash' \) \
                        -newer ../direct.started -exec cp '{}' . \;
                fi
            done
        ) || echo "Debugger report collection failed; see debugger/lldb.log" >&2
    fi
    cat app.stdout
    echo "Generated draw exited $status (124 indicates timeout). See app.stderr, app.stdout and apple-tools.log." >&2
    exit "$status"
fi
(( failed == 0 )) || { echo "Apple tool check failed. See apple-tools.log." >&2; exit 1; }

# The bundle entry already checked each fenced packet and pixel, including EOF.
# Require its receipt as well as the paths actually opened by dyld and the ICD loader.
trap 'echo "Receipt check failed at line $LINENO: $BASH_COMMAND" >&2' ERR
test "$(wc -c <frames.bin)" -eq 11372952
grep -Fx cocoa app.stdout
grep -Ex 'VK_(EXT_metal|MVK_macos)_surface' app.stdout
grep -Fx "physical_device_index=$adapter" app.stdout
grep -Ex 'device_uuid=[[:xdigit:]]{32}' app.stdout
grep -Fx driver_id=14 app.stdout  # VK_DRIVER_ID_MOLTENVK
for field in graphics_family present_family graphics_queue_flags; do
    grep -Ex "$field=[0-9]+" app.stdout
done
tag_field=gpu_frame_tag
if [[ $mode == --staging-host-only ]]; then tag_field=cpu_frame_tag; fi
if [[ $mode == --generated-draw || $mode == --generated-draw-shared-fence ]]; then
    if grep -Eq '^(gpu|cpu)_frame_tag=' app.stdout; then
        echo "Unexpected frame tag in $mode" >&2; exit 1
    fi
else
    sed -n "s/^$tag_field=//p" app.stdout >"${tag_field%%_*}-tags.txt"
    diff -u <(seq 1 12) "${tag_field%%_*}-tags.txt"
fi
# Ordinary and quiet-tag runs keep visibility, image and slot logging out of the maps.
if [[ $mode == --generated-draw* || $mode == --staging*quiet-tag ]]; then
    if grep -Eq '^(staging_memory_flags|visibility|acquired_image|staging_slot)=' app.stdout; then
        echo "Unexpected staging logs in $mode" >&2; exit 1
    fi
    if [[ $mode == --staging*quiet-tag ]]; then
        awk '/^fenced_presented_frame=11$/ {done=1} /^gpu_frame_tag=/ && !done {exit 1}' app.stdout
    fi
else
    for field in staging_memory_flags visibility acquired_image; do
        test "$(grep -c "^$field=" app.stdout)" -eq 12
    done
    sed -n 's/^staging_slot=//p' app.stdout >staging-slots.txt
    if [[ $mode == --trace-fresh-staging ]]; then
        diff -u <(seq 0 11) staging-slots.txt
    else
        diff -u <(seq 0 11 | sed 's/.*/0/') staging-slots.txt
    fi
fi
# Check the last acquisition attempt for each mapped frame. Timeout and
# out-of-date attempts have no mapping. Handle values are process-local.
if [[ $mode == --trace-shared-fence || $mode == --trace-split-fence ]]; then
    awk -F= -v mode="$mode" '
        function reject(reason) {
            print mode, "mapped frame", $2, reason, "(acquire", acq, "submit", submitted ")" > "/dev/stderr"
            exit 1
        }
        /^fence_frame=/ {frame=$2; acq=submitted=steps=""}
        /^acquire_fence=/ {acq=$2}
        /^submit_fence=/ {submitted=$2}
        /^(acquire|present)_result=(0|1000001003)$/ {steps=steps "/" $1}
        /^(acquire_wait|submit_reset|submit|submit_wait|acquire_reset)_result=0$/ {steps=steps "/" $1}
        /^fenced_presented_frame=/ {
            if (steps != "/acquire_result/acquire_wait_result/submit_reset_result/submit_result/submit_wait_result/present_result/acquire_reset_result")
                reject("unexpected fence results " steps)
            if ("f" frame != "f" $2 || length(acq) != 16 || length(submitted) != 16 ||
                acq !~ /^[0-9a-f]+$/ || submitted !~ /^[0-9a-f]+$/ || acq ~ /^0+$/ || submitted ~ /^0+$/)
                reject("missing frame or invalid fence handle")
            if (mode == "--trace-split-fence") {
                if ("h" acq == "h" submitted) reject("shared fence in split mode")
                if (count && "h" persistent != "h" submitted) reject("graphics fence changed")
                persistent=submitted
            } else if ("h" acq != "h" submitted) reject("distinct fences in shared mode")
            print frame, acq, submitted
            count++
        }
        END {if (count != 12) exit 1}
    ' app.stdout >fence-pairs.txt
elif grep -Eq '^(fence_frame|acquire_fence|submit_fence|(acquire|acquire_wait|submit_reset|submit|submit_wait|present|acquire_reset)_result)=' app.stdout; then
    echo "Unexpected fence trace in $mode" >&2; exit 1
fi
if [[ $mode == --staging-host-only ]]; then
    if grep -q '^gpu_frame_tag=' app.stdout; then echo "Unexpected GPU tag in $mode" >&2; exit 1; fi
fi
for field in swapchain_width=720 swapchain_height=450 swapchain_width=511 swapchain_height=293; do
    grep -Fx "$field" app.stdout
done
for field in fenced_presented_frame checked_frame; do
    sed -n "s/^$field=//p" app.stdout >"$field.txt"
    diff -u <(seq 0 11) "$field.txt"
done
# Apple and the loader can spell the same path through symlinks or '..'.
require_file() {
    local wanted=$1 list=$2 path
    while IFS= read -r path; do
        if [[ "$path" -ef "$wanted" ]]; then return 0; fi
    done <"$list"
    echo "Missing $wanted in $list" >&2
    return 1
}
sed -n 's/.*Found ICD manifest file \(.*\), version .*/\1/p' app.stderr >icd-paths.txt
sed -En 's/^dyld\[[0-9]+\]: <[^>]+> (\/.*)$/\1/p' app.stderr >dyld-images.txt
require_file "$manifest" icd-paths.txt
for library in libvulkan.1.dylib libMoltenVK.dylib SDL3.framework/SDL3; do
    require_file "$frameworks/$library" dyld-images.txt
done
