#!/usr/bin/env bash
# Qualify the same-run universal app from a normal directory on the Mac.
set -Eeuo pipefail
if [[ ( $# != 2 && ( $# != 3 || $3 != --monitor-selection ) ) || $(uname -sm) != 'Darwin arm64' ]]; then
    echo "Usage on Apple silicon: $0 EXTRACTED_TRANSPORT NEW_REPORT [--monitor-selection]" >&2; exit 2
fi
example=$(cd "$(dirname "$0")" && pwd)
transport=$(cd "$1" && pwd)
app="$transport/Tower Vulkan Window.app"
bin="$app/Contents/MacOS/TowerVulkanWindow"
fw="$app/Contents/Frameworks"
mkdir "$2"
cd "$2"
report=$PWD
trap 'echo "failed at line $LINENO: $BASH_COMMAND" >&2' ERR
cp "$transport"/{app-source.txt,compiler-source.txt,archive.sha256,inventory.sha256} .
(cd "$transport" && shasum -a 256 -c archive.sha256 inventory.sha256 && cd geometry && shasum -a 256 -c SHA256SUMS)
tar -xzOf "$transport/Tower-Shader-Window-macOS-universal.tar.gz" \
    'Tower Vulkan Window.app/Contents/MacOS/TowerVulkanWindow' | cmp - "$bin"
{ uname -smr; sw_vers; sysctl hw.model hw.logicalcpu; system_profiler SPDisplaysDataType; } >host.txt
codesign --verify --deep --strict --verbose=2 "$app" 2>seal.log
codesign -dvv "$app" 2>identity.txt
grep -Fx 'Identifier=org.tower.sample.vulkanwindow' identity.txt
lipo -archs "$bin" >slices.txt
lipo "$bin" -verify_arch arm64 x86_64
shasum -a 256 "$bin" >executable.sha256

mkdir launch
cd launch
status=0
gtimeout -k 3s 30s "$bin" --list-display-modes >../app.stdout 2>../app.stderr || status=$?
echo "$status" >../app.exit
(( status == 0 )) || exit "$status"
grep -Fx cocoa ../app.stdout
xcrun clang -arch arm64 -fobjc-arc -DTOWER_DISPLAY_INVENTORY -F "$fw" "$example/exclusive_quartz.m" \
    "$transport/inventory.o" "$transport/geometry/runtime.o" "$fw/SDL3.framework/SDL3" \
    -Xlinker -rpath -Xlinker "$fw" -framework AppKit -framework CoreVideo -framework CoreGraphics \
    -framework CoreFoundation -framework Foundation -o ../observe >../link.log 2>&1
gtimeout -k 3s 30s "$report/observe" --inventory >../sdl.stdout 2>../sdl.stderr
diff -u ../sdl.stdout ../app.stdout

# Stop at the bundle entry to verify every probe has a resolved location.
# A call to a guarded API stops the replay before normal process exit.
cat >../listing.lldb <<'LLDB'
settings set target.disable-aslr false
breakpoint set -n bundle_main
breakpoint set -n SDL_CreateWindow
breakpoint set -n SDL_CreateWindowWithProperties
breakpoint set -n SDL_Vulkan_LoadLibrary
breakpoint set -n vkCreateInstance
breakpoint set -n vkCreateDevice
process launch -o ../replay.stdout -e ../replay.stderr
breakpoint list
script print("all_probes_resolved=%s" % all(bp.GetNumResolvedLocations() > 0 for bp in lldb.target.breakpoint_iter()))
continue
process status
script print("breakpoint_hits=%s" % [bp.GetHitCount() for bp in lldb.target.breakpoint_iter()])
LLDB
gtimeout -k 3s 60s xcrun lldb --batch --no-lldbinit -s ../listing.lldb -- "$bin" --list-display-modes >../lldb.log 2>&1
grep -Fx 'all_probes_resolved=True' ../lldb.log
grep -Fx 'breakpoint_hits=[1, 0, 0, 0, 0, 0]' ../lldb.log
grep -E '^Process [0-9]+ exited with status = 0( |$)' ../lldb.log
cmp ../replay.stdout ../app.stdout
cd "$report"
if [[ ${3:-} == --monitor-selection ]]; then
    "$example/check_monitor_selection.sh" "$bin" "$PWD/observe" "$PWD/app.stdout" monitors
fi
"$example/check_exclusive.sh" "$app" "$PWD/observe" exclusive "$PWD/app.stdout" >exclusive.log 2>&1
