#!/usr/bin/env bash
set -euo pipefail
source build/qualification/env
ulimit -c 0
rt=/usr/lib/llvm-19/lib/clang/19/lib/linux
for san in asan tsan; do
    pass=(-passes=forceattrs,asan -force-attribute=sanitize_address -asan-globals-live-support=0)
    if [[ $san == tsan ]]; then pass=('-passes=forceattrs,tsan-module,function(tsan)' -force-attribute=sanitize_thread -tsan-handle-cxx-exceptions=false); fi
    for mod in candidate runtime; do
        input=$mod.ll; if [[ $mod == runtime ]]; then input=runtime.bc; fi
        opt "${pass[@]}" -S "$d/native/$input" -o "$d/native/$mod.$san.ll"
        llc -filetype=obj -relocation-model=pic "$d/native/$mod.$san.ll" -o "$d/native/$mod.$san.o"
    done
    sed -n '/^define .*@tower.fn.window_options(/,/^}/p' "$d/native/candidate.$san.ll" | rg "__${san}_" >"$d/evidence/instrumented-$san.log"
    clang-19 -pie -Wl,--wrap=main,--defsym=__wrap_main=bundle_main,-Map,"$d/evidence/$san.map" "$d/native/candidate.$san.o" "$d/native/runtime.$san.o" "$rt/libclang_rt.$san-x86_64.so" "$d/deps/libSDL3.so.0" "$d/deps/usr/lib/x86_64-linux-gnu/libvulkan.so.1" -latomic -lm -o "$d/native/$san"
    for mode in generated-draw generated-draw-shared-fence; do
        for leaks in 0 1; do
            [[ $san != tsan || $leaks == 0 ]] || continue
            report="$d/evidence/$san-$mode-$leaks"; mkdir "$report"
            (cd "$report"; status=0
            timeout -k 5 45 env LD_PRELOAD="$rt/libclang_rt.$san-x86_64.so" LD_LIBRARY_PATH="$rt:$LD_LIBRARY_PATH" ASAN_OPTIONS=detect_leaks=$leaks TSAN_OPTIONS=halt_on_error=1 "$d/native/$san" "--$mode" --adapter 0 >stdout 2>stderr || status=$?
            echo "$status" >exit
            if [[ -s frames.bin ]]; then sha256sum frames.bin >sha256; cmp sha256 "$d/evidence/warm-base/sha256"; gzip -1 frames.bin; fi)
        done
    done
done
