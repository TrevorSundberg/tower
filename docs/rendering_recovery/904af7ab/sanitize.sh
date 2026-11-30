#!/usr/bin/env bash
set -euxo pipefail
. .work/paths
ulimit -c 0
cd "$B"
rt=/usr/lib/llvm-19/lib/clang/19/lib/linux
for san in asan tsan; do
 pass=(-passes=forceattrs,asan -force-attribute=sanitize_address -asan-globals-live-support=0)
 if [[ $san == tsan ]]; then pass=('-passes=forceattrs,tsan-module,function(tsan)' -force-attribute=sanitize_thread -tsan-handle-cxx-exceptions=false); fi
 for mod in after runtime; do
    input=after.ll; if [[ $mod == runtime ]]; then input=runtime.bc; fi
    opt "${pass[@]}" -S "$input" -o "$mod.$san.ll"
    llc -filetype=obj -relocation-model=pic "$mod.$san.ll" -o "$mod.$san.o"
 done
 sed -n '/^define .*@bundle_main(/,/^}/p' "after.$san.ll" | grep -E "define|__${san}_|SDL_GetBasePath|@chdir" >"$E/$san-function.log"
 grep -E "__${san}_" "$E/$san-function.log" >/dev/null
 clang-19 -pie -Wl,--wrap=main,--defsym=__wrap_main=bundle_main,-rpath-link,"$S" "after.$san.o" "runtime.$san.o" "$rt/libclang_rt.$san-x86_64.so" "$OLDK/lib/libSDL3.so.0" "$S/libvulkan.so.1" -latomic -Wl,-Map,"$E/$san.map" -o "$L/$san"
 (cd / && env LD_PRELOAD="$rt/libclang_rt.$san-x86_64.so" LD_LIBRARY_PATH="$rt:$LD_LIBRARY_PATH" ASAN_OPTIONS=detect_leaks=0 TSAN_OPTIONS=halt_on_error=1 "$L/$san" --push-colors 2643169 5941784 --frames 95) > "$E/$san.out" 2> "$E/$san.err"
 grep -Fx presented_frames=95 "$E/$san.out"
done
