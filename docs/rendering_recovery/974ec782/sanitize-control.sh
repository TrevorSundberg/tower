#!/usr/bin/env bash
set -euxo pipefail
. build/linux-env
ulimit -c 0
cd "$l"
rt=/usr/lib/llvm-19/lib/clang/19/lib/linux
for san in asan tsan; do
    pass=(-passes=forceattrs,asan -force-attribute=sanitize_address -asan-globals-live-support=0)
    if [[ $san == tsan ]]; then pass=('-passes=forceattrs,tsan-module,function(tsan)' -force-attribute=sanitize_thread -tsan-handle-cxx-exceptions=false); fi
    for mod in window runtime; do
        input=window.ll; if [[ $mod == runtime ]]; then input=runtime.bc; fi
        opt "${pass[@]}" -S "$input" -o "$mod.$san.ll"
        llc -filetype=obj -relocation-model=pic "$mod.$san.ll" -o "$mod.$san.o"
    done
    sed -n '/^define .*@bundle_main(/,/^}/p; /^define .*@tower.fn.check_capture_stream(/,/^}/p' "window.$san.ll" | grep -E "define|__${san}_|fopen|fseek|@chdir" >"$e/$san-functions.log"
    grep -E "__${san}_" "$e/$san-functions.log" >/dev/null
    clang-19 -pie -Wl,--wrap=main,--defsym=__wrap_main=bundle_main,-rpath-link,"$r/build/public/tools/usr/lib/x86_64-linux-gnu" "window.$san.o" "runtime.$san.o" "$rt/libclang_rt.$san-x86_64.so" "$l/libSDL3.so.0" "$r/build/public/tools/usr/lib/x86_64-linux-gnu/libvulkan.so.1" -latomic -lm -Wl,-Map,"$e/linux-$san.map" -o "resources/$san"
    mkdir -p "run-$san"
    (cd "run-$san"; status=0; timeout 50 env LD_PRELOAD="$rt/libclang_rt.$san-x86_64.so" LD_LIBRARY_PATH="$rt:$LD_LIBRARY_PATH" ASAN_OPTIONS=detect_leaks=1 TSAN_OPTIONS=halt_on_error=1 "../resources/$san" --generated-draw >"$e/linux-$san.log" 2>&1 || status=$?; echo "$san=$status" >>"$e/sanitizer-exits")
done
mkdir -p asan-address
(cd asan-address && timeout 50 env LD_PRELOAD="$rt/libclang_rt.asan-x86_64.so" LD_LIBRARY_PATH="$rt:$LD_LIBRARY_PATH" ASAN_OPTIONS=detect_leaks=0 ../resources/asan --generated-draw >"$e/linux-address.log" 2>&1)
cmp asan-address/frames.bin capture/frames.bin
