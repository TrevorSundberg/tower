#!/bin/bash
set -euxo pipefail
source build/qualification/host-env.sh
export PATH="/usr/lib/llvm-19/bin:$PATH"
export TOWER_TOOLS_BUILD="$PWD/build/tools-cmake"
tool=$(bash playground/scripts/build-bootstrap.sh --tools instrument_llvm)
ordinary=$PWD/build/generated-draw
root=$PWD
for mode in address thread; do
    case_dir=$root/build/$mode
    mkdir -p "$case_dir"
    (
        cd "$case_dir"
        llvm-dis "$ordinary/runtime.bc" -o runtime.input.ll
        for unit in window runtime; do
            input="$ordinary/window.ll"
            if [[ $unit = runtime ]]; then input=runtime.input.ll; fi
            "$tool/instrument_llvm" "$mode" "$input" "$unit.ll"
            llc -relocation-model=pic -function-sections -data-sections -filetype=obj "$unit.ll" -o "$unit.o"
        done
        clang -fsanitize="$mode" -Wl,--gc-sections,-Map,window.map window.o runtime.o -l:libSDL3.so.0 -l:libvulkan.so.1 -latomic -o tower_vulkan_window
        nm -u window.o > instrumentation.txt
        cp "$ordinary/"{run,check,check_frames,fixture,initial.bin,inputs.bin,color.bin,zero.bin,three.bin,count.spv,triangle.spv,draw_color.spv} .
        rc=0
        timeout 30 ./run --adapter 0 >"$root/build/qualification/$mode.log" 2>&1 || rc=$?
        echo "$rc" > "$root/build/qualification/$mode.status"
        if [[ $rc = 0 ]]; then cmp frames.bin "$ordinary/frames.bin"; fi
        if [[ $mode = address && $rc != 0 ]]; then
            ASAN_OPTIONS=detect_leaks=0 timeout 30 ./run --adapter 0 >"$root/build/qualification/address-only.log" 2>&1
            cmp frames.bin "$ordinary/frames.bin"
        fi
    )
done
