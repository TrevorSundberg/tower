#!/usr/bin/env bash
# Reuse the verified same-run bundle resources for an independent native arm64 link.
set -euo pipefail
if [[ $# != 2 || $(uname -sm) != 'Darwin arm64' ]]; then
    echo "Usage on Apple silicon: $0 EXTRACTED_TRANSPORT NEW_REPORT" >&2; exit 2
fi
example=$(cd "$(dirname "$0")" && pwd)
transport=$(cd "$1" && pwd)
objects="$transport/geometry"
released="$transport/Tower Vulkan Window.app"
mkdir "$2"
report=$(cd "$2" && pwd)
cd "$report"
set -x
test "$(git -C "$example" rev-parse HEAD)" = "$(cat "$transport/app-source.txt")"
grep -Fx dcd640ac37b163d1839406129ef1766ec4d32d09 "$transport/compiler-source.txt"
cp "$transport"/{app-source.txt,compiler-source.txt,compiler.sha256,archive.sha256,build-tools.txt} .
(cd "$objects" && shasum -a 256 -c SHA256SUMS)
cp "$objects/SHA256SUMS" link-inputs.sha256
sw_vers
sysctl hw.model hw.logicalcpu
system_profiler SPDisplaysDataType
xcrun clang --version
codesign --verify --deep --strict "$released"

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
app="$work/Tower Vulkan Window.app"
contents="$app/Contents"
mkdir -p "$contents/MacOS"
for member in Info.plist Frameworks Resources; do ditto "$released/Contents/$member" "$contents/$member"; done
fw="$contents/Frameworks"
exe=Contents/MacOS/TowerVulkanWindow
xcrun clang -arch arm64 -mmacosx-version-min=12.0 -Wl,-e,_bundle_main,-rpath,@executable_path/../Frameworks \
    "$objects/sample.o" "$objects/runtime.o" "$fw/libvulkan.1.dylib" "$fw/SDL3.framework/SDL3" -o "$app/$exe"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict "$app"
test "$(lipo -archs "$app/$exe")" = arm64
otool -L "$app/$exe"
xcrun clang -arch arm64 -fobjc-arc -Dobserve=observe_geometry "$example/quartz_window.m" "$example/quartz_resize.m" \
    "$objects/observer.o" -framework AppKit -framework CoreGraphics -framework CoreFoundation -framework Foundation -o observe
(cd "$app" && shasum -a 256 "$exe") >native-executable.sha256
(cd "$released" && shasum -a 256 "$exe") >universal-executable.sha256
shasum -a 256 observe >observer.sha256
tar -czf arm64-app.tar.gz -C "$work" 'Tower Vulkan Window.app'
shasum -a 256 arm64-app.tar.gz >arm64-app.sha256

failed=0
for build in native universal; do
    binary_app=$app
    if [[ $build == universal ]]; then binary_app=$released; fi
    for style in decorated borderless; do
        label=$build-$style
        status=0
        "$example/check_transitions.sh" "$binary_app" "$report/observe" "$style" "$label" --geometry-cycles >"$label.log" 2>&1 || status=$?
        cat "$label.log"
        echo "$status" >"$label.exit"
        if (( status != 0 )); then failed=1; fi
    done
done
exit "$failed"
