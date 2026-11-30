#!/usr/bin/env bash
set -euxo pipefail
source /tmp/tower12/env
w=/var/tmp/vk-d3572146
p=$w/packet
rt=/tmp/tower12/sysroot/usr/lib/llvm-19/lib/clang/19/lib/linux
sys=/tmp/tower12/sysroot/usr/lib/x86_64-linux-gnu
export LD_LIBRARY_PATH="$rt:$LD_LIBRARY_PATH"
# Keep layer mapped for stack names. Enable leak checks for every lifetime probe.
export LD_PRELOAD="$rt/libclang_rt.asan-x86_64.so:$sys/libVkLayer_khronos_validation.so"
export ASAN_OPTIONS=halt_on_error=1:detect_leaks=1:fast_unwind_on_malloc=0:malloc_context_size=12
export ASAN_SYMBOLIZER_PATH=/tmp/tower12/sysroot/usr/bin/llvm-symbolizer-19
run() {
    local tag=$1 status
    shift
    if "$@" > "$p/logs/$tag.log" 2>&1; then status=0; else status=$?; fi
    echo "$status" > "$p/logs/$tag.exit"
    echo "$tag: $status"
}
run full-resident /tmp/tower12/build/address 0
for mode in device pool allocate record record-clear submit full; do
    for n in 1 4; do
        run "probe-$mode-$n-sync" "$w/out/probe/probe" "$mode" "$n" sync
    done
done
for mode in allocate record-clear submit full; do
    run "probe-$mode-1-core" "$w/out/probe/probe" "$mode" 1 core
done
