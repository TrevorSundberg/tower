#!/usr/bin/env bash
# Apple silicon desktop run from a checksummed Linux package transport.
set -Eeuo pipefail
if [[ ( $# != 2 && ! ( $# == 3 && ( $3 == --perspective || $3 == --three-quarter ) ) ) || $(uname -sm) != 'Darwin arm64' ]]; then
    echo "Usage on Apple silicon: $0 TRANSPORT NEW_REPORT [--perspective|--three-quarter]" >&2; exit 2
fi
here=$(cd "$(dirname "$0")" && pwd)
transport=$(cd "$1" && pwd)
mkdir "$2"
cd "$2"
report=$PWD
trap 'echo "Failed at line $LINENO: $BASH_COMMAND" >&2' ERR
archive=Tower-Bound-Vertex-macOS-universal.tar.gz
(cd "$transport" && shasum -a 256 -c SHA256SUMS) >transport-check.log
cp "$transport/SHA256SUMS" transport.sha256
cp "$transport"/{app-source.txt,compiler-source.txt,compiler.sha256} .
test "$(git -C "$here" rev-parse HEAD)" = "$(cat app-source.txt)"
work=$(mktemp -d)
pid=
stop_game() {
    if [[ -z $pid ]]; then return; fi
    if kill -0 "$pid" 2>/dev/null && ! kill -TERM "$pid" && kill -0 "$pid" 2>/dev/null; then
        echo 'TERM delivery failed for the running game' >&2
    fi
    for ((i=0; i<50; i++)); do
        if ! kill -0 "$pid" 2>/dev/null; then break; fi
        sleep .1
    done
    if kill -0 "$pid" 2>/dev/null; then echo 'Game quit timed out' >&2; kill -KILL "$pid" || echo "KILL delivery failed" >&2; fi
    local status=0
    wait "$pid" || status=$?
    echo "$status" >app.exit
    pid=
}
trap 'stop_game; rm -rf -- "$work"' EXIT
tar xzf "$transport/$archive" -C "$work"
app="$work/Tower Vulkan Window.app"
bin="$app/Contents/MacOS/TowerVulkanWindow"
fw="$app/Contents/Frameworks"
modules="$app/Contents/Resources/bound_vertex"
{
    uname -smr; sw_vers; sysctl hw.logicalcpu hw.model; system_profiler SPDisplaysDataType
    file "$bin"; lipo "$bin" -verify_arch arm64 x86_64; otool -arch arm64 -hvL "$bin"
    codesign --verify --deep --strict --all-architectures --verbose=2 "$app"
    shasum -a 256 "$bin" "$fw"/*.dylib "$fw/SDL3.framework/SDL3" "$modules"/*
    xcrun clang --version
} >guest.log 2>&1
(cd "$modules" && shasum -a 256 -c -) >modules.log <<'SUMS'
5bcb21a74b862fe326274d4e22037deb10767225887ad22cae506354981adef7  vertex.spv
cd6708d5765719ac37ee7e2b838c243b1fc0ac23f5c6f453481e686059b6e447  fragment.spv
SUMS
if [[ $# == 3 ]]; then
    (cd "$modules" && shasum -a 256 -c -) >>modules.log <<'SUMS'
fc6e7255aec78c1d23dd93e13ae3cacd6e9cb5eac28a314650df3fee690f8ad7  perspective_vertex.spv
42b2c8e137924f509b020c2133fcd9133a2542c00d205c6ad6179aee269f4094  smooth_fragment.spv
SUMS
fi
if [[ ${3:-} == --three-quarter ]]; then
    (cd "$modules" && shasum -a 256 -c -) >>modules.log <<'SUMS'
79d06d1dc93a4795f6d5832af1a864aad3f8874228284072a07027416b8c452c  three_quarter_fragment.spv
SUMS
fi
xcrun clang -arch arm64 -fobjc-arc "$here/bound_vertex_quartz.m" "$here/quartz_resize.m" \
    "$transport/observer.o" "$transport/runtime.o" -framework AppKit -framework CoreGraphics \
    -framework CoreFoundation -framework Foundation -o "$work/observe"
shasum -a 256 "$work/observe" >observer.sha256
if compgen -e | grep -E '^(MVK_CONFIG_|METAL_DEVICE_WRAPPER_TYPE$|VK_(DRIVER_FILES|ICD_FILENAMES|INSTANCE_LAYERS)$)'; then
    echo 'Inherited driver overrides would change the qualification' >&2; exit 1
fi
export VK_LOADER_SEARCH_ONLY_IN_BUNDLE=1 VK_LOADER_DEBUG=driver SDL_EVENT_LOGGING=1
# Preserve the mixed-mode refusal and the ordinary twelve-frame positive control.
status=0
gtimeout -k 3s 10s "$bin" --bound-vertex --generated-draw >mixed.log 2>&1 || status=$?
echo "$status" >mixed.exit
[[ $status == 2 ]]
grep -F 'Tower Vulkan Window [' mixed.log
generated_status=0
"$here/check_native.sh" "$app" arm64 0 "$report/generated" >generated-check.log 2>&1 || generated_status=$?
echo "$generated_status" >generated.exit

check_scene() {
    local scene=$1 receipt=presented_swapped_colors status=0 field module digest wrong
    local args=(--bound-vertex)
    local stages=(vertex fragment)
    if [[ $scene != flat ]]; then
        args+=("--$scene")
        receipt=presented_edited_value
        stages=(perspective_vertex smooth_fragment)
        if [[ $scene == three-quarter ]]; then stages[1]=three_quarter_fragment; fi
    fi
    args+=(--undecorated --adapter 0)
    echo "${args[*]}" >app.args
    MVK_CONFIG_TRACE_VULKAN_CALLS=1 DYLD_PRINT_LIBRARIES=1 "$bin" "${args[@]}" >app.stdout 2>app.stderr &
    pid=$!
    for ((i=0; i<150; i++)); do
        if grep -Fxq "$receipt=0" app.stdout || ! kill -0 "$pid" 2>/dev/null; then break; fi
        sleep .1
    done
    grep -Fx "$receipt=0" app.stdout
    TOWER_VERIFY_VERTEX_SCENE=$scene gtimeout -k 3s 65s "$work/observe" "$pid" 1 >observer.log 2>&1 || status=$?
    echo "$status" >observer.exit
    stop_game
    cat observer.log
    [[ $status == 0 && $(cat app.exit) == 0 ]]
    grep -Fx cocoa app.stdout
    grep -Ex 'VK_(EXT_metal|MVK_macos)_surface' app.stdout
    grep -Fx 'physical_device_index=0' app.stdout
    grep -Fx 'driver_id=14' app.stdout
    for field in device_uuid graphics_family present_family; do
        diff <(grep "^$field=" "$report/generated/app.stdout") <(grep "^$field=" app.stdout)
    done
    grep -Ex 'format=(37|44)' app.stdout
    if grep -E '^format=' app.stdout | grep -Ev '^format=(37|44)$'; then
        echo 'The desktop oracle requires an eight-bit UNORM swapchain at every extent' >&2; exit 1
    fi
    for module in "${stages[@]}"; do
        digest=$(shasum -a 256 "$modules/$module.spv" | cut -d' ' -f1)
        grep -Fx "$digest" app.stdout
    done
    "$work/observe" --returns app.stderr >trace-counts.txt
    "$here/check_loaded_images.sh" "$app"
    # The shared decoder must reject this same PNG with a different profile digest.
    wrong=$(shasum -a 256 "$bin" | cut -d' ' -f1)
    status=0
    "$work/observe" --sample original.png "$wrong" 0 >wrong-profile.log 2>&1 || status=$?
    [[ $status == 1 ]]
    grep -F 'missing or mismatched capture ICC profile' wrong-profile.log
    shasum -a 256 ./*.png ./*.icc app.stdout app.stderr >captures.sha256
}

check_scene flat
if [[ $# == 3 ]]; then
    mkdir "$report/perspective"
    cd "$report/perspective"
    check_scene perspective
fi
if [[ ${3:-} == --three-quarter ]]; then
    mkdir "$report/three-quarter"
    cd "$report/three-quarter"
    check_scene three-quarter
fi
codesign --verify --deep --strict "$app"
[[ $generated_status == 0 ]]
