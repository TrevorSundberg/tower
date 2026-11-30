#!/usr/bin/env bash
set -euxo pipefail
source build/mac-diag/run.env
ulimit -c 0
export PATH=/usr/lib/llvm-19/bin:$PATH
rt=/usr/lib/llvm-19/lib/clang/19/lib/linux
cd "$d/native"
for san in asan tsan; do
    pass=(-passes=forceattrs,asan -force-attribute=sanitize_address -asan-globals-live-support=0)
    if [[ $san == tsan ]]; then pass=('-passes=forceattrs,tsan-module,function(tsan)' -force-attribute=sanitize_thread -tsan-handle-cxx-exceptions=false); fi
    for mod in candidate runtime; do
        input=$mod.ll; if [[ $mod == runtime ]]; then input=runtime.bc; fi
        opt "${pass[@]}" -S "$input" -o "$mod.$san.ll"
        llc -filetype=obj -relocation-model=pic "$mod.$san.ll" -o "$mod.$san.o"
    done
    rg "^define .*run_window_frames" candidate.$san.ll >"$d/receipts/$san-functions.log"
    sed -n '/^define .*@tower.fn.run_window_frames(/,/^}/p' candidate.$san.ll | rg '__asan_|__tsan_' >>"$d/receipts/$san-functions.log"
    clang-19 -pie -Wl,--wrap=main,--defsym=__wrap_main=bundle_main,-rpath-link,"$d/deps/usr/lib/x86_64-linux-gnu" candidate.$san.o runtime.$san.o "$rt/libclang_rt.$san-x86_64.so" "$d/refs/Tower shaders/lib/libSDL3.so.0" "$d/deps/usr/lib/x86_64-linux-gnu/libvulkan.so.1" -latomic -lm -Wl,-Map,"$d/receipts/$san.map" -o "$san"
    for mode in trace-reused-staging trace-fresh-staging; do
        for leaks in 0 1; do
            [[ $san != tsan || $leaks == 0 ]] || continue
            report="$d/receipts/$san-$mode-$leaks"; mkdir "$report"
            (cd "$report"; status=0; timeout -k 5s 60s env LD_PRELOAD="$rt/libclang_rt.$san-x86_64.so" LD_LIBRARY_PATH="$rt:$LD_LIBRARY_PATH" ASAN_OPTIONS=detect_leaks=$leaks TSAN_OPTIONS=halt_on_error=1 "$d/native/$san" "--$mode" --adapter 0 >app.stdout 2>app.stderr || status=$?; echo "$status" >app.exit; if [[ -s frames.bin ]]; then cmp frames.bin "$d/receipts/base/frames.bin"; fi)
        done
    done
done
