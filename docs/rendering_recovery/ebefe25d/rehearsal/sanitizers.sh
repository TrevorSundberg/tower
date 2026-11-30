#!/usr/bin/env bash
set -euxo pipefail
d=$PWD/build/monitor
ev=$d/evidence/rehearsal
TOWER_TOOLS_BUILD="$d/inst-tools" TOWER_BUILD_JOBS=2 bash playground/scripts/build-bootstrap.sh --tools instrument_llvm
cd "$d/linux"
lib=$d/linux/tower-vulkan-window/lib
export LD_LIBRARY_PATH="$lib:$d/tools/usr/lib/x86_64-linux-gnu"
for mode in address thread; do
    "$d/inst-tools/bin/instrument_llvm" "$mode" planner-only.ll "$mode.ll"
    clang-19 -O1 -target x86_64-unknown-linux-gnu -c "$mode.ll" -o "$mode.o"
    clang-19 -fsanitize="$mode,undefined" -I . -I "$d/sdk/SDL3.framework/Headers" -c "$ev/inventory_bridge.c" -o "$mode-bridge.o"
    clang-19 -fsanitize="$mode,undefined" "$mode.o" bounds.o "$mode-bridge.o" runtime.o "$lib/libSDL3.so.0" -lm -Wl,-Map,"$ev/$mode.map" -o "$mode-plan"
done
# The second TSan startup trial used the same objects in a non-PIE executable.
clang-19 -no-pie -fsanitize=thread,undefined thread.o bounds.o thread-bridge.o runtime.o "$lib/libSDL3.so.0" -lm -Wl,-Map,"$ev/thread.map" -o thread-plan
