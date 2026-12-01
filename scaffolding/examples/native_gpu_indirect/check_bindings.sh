#!/usr/bin/env bash
# Invoked by make in the build directory, with a real presentable Vulkan device.
set -euo pipefail

run() {
    local label=$1 expected=$2 status=0
    shift 2
    "$@" > "$label.log" 2>&1 || status=$?
    cat "$label.log"
    if (( status != expected )); then
        echo "$label exited $status, expected $expected" >&2
        exit 1
    fi
    if grep -Ei 'VUID-|validation (error|warning)|SYNC-HAZARD' "$label.log"; then exit 1; fi
}

for name in bound swapped vertex_ranges computed_color perspective edited; do
    run "$name" 0 "./$name.window" --small
    scene=vertex_color
    case $name in perspective|edited) scene=perspective;; esac
    args=()
    case $name in swapped|edited) args+=(--edited);; esac
    ./pixels "$scene" "${args[@]}" < surface.rgba
    cp surface.rgba "$name.rgba"
done
./reference triangle 720 450 > uniform-expected.rgba
for name in uniform uniform_ranges; do
    run "$name" 0 "./$name.window"
    cmp uniform-expected.rgba surface.rgba
done
grep -qx 'vertex_count=3' uniform.log

run frame_readbacks 0 ./frame_readbacks.window --small
grep -qx 'vertex_count=3' frame_readbacks.log
test "$(grep -c '^vertex_count=' frame_readbacks.log)" -eq 1
test "$(grep -cx 'fenced_height=32' frame_readbacks.log)" -eq 2
./reference clear 64 32 > clear-expected.rgba
cmp clear-expected.rgba surface.rgba

for name in wrong_format wrong_usage unknown_usage wrong_uniform; do
    args=(--small)
    if [[ $name == wrong_uniform ]]; then args=(); fi
    run "$name" 1 "./$name.window" "${args[@]}"
done
grep -qx 'unsupported native buffer usage or extent' unknown_usage.log
grep -qx 'unsupported vertex format or location' wrong_format.log
for name in wrong_usage wrong_uniform; do grep -qx 'Vulkan frame buffer lacks requested usage or range' "$name.log"; done

for point in normal descriptor submit; do
    expected=1
    if [[ $point == normal ]]; then expected=0; fi
    run "$point" "$expected" env "TOWER_FRAME_FAILURE=$point" ./controls
    sed -n 's/^descriptor_pool=//p' "$point.log" | sort > "$point.pools"
    sed -n 's/^released_pool=//p' "$point.log" | sort > "$point.released"
    cmp "$point.pools" "$point.released"
    test "$(sort -u "$point.pools" | wc -l)" -eq 2
    if [[ $point == normal ]]; then
        cmp uniform-expected.rgba surface.rgba
        test "$(sed -n 's/^allocated_set=//p' normal.log | sort -u | wc -l)" -eq 2
        fence=$(sed -n 's/^submitted_fence=//p' normal.log)
        test -n "$fence"
        sed -n '/^submitted_fence=/,/^released_pool=/p' normal.log | grep -x "completed_fence=$fence"
    else
        grep -qx 'VkResult=-2' "$point.log"
    fi
done
grep -qx 'refused fragment descriptor allocation' descriptor.log
if grep '^submitted_fence=' descriptor.log; then exit 1; fi
sed -n '/^refused submission$/,/^released_pool=/p' submit.log | grep -x 'device_idle=0'

for mode in range usage ended pass foreign retired; do
    run "rebind-$mode" 1 env "TOWER_REBIND=$mode" ./vertex_rebind.window --small
    grep -qx 'primed vertex slot' "rebind-$mode.log"
    case $mode in
        range|usage|foreign|retired) expected='Vulkan frame buffer lacks requested usage or range';;
        ended|pass) expected='invalid Vulkan render pass';;
    esac
    grep -qx "$expected" "rebind-$mode.log"
done
