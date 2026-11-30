set -euo pipefail
source build/mac-perspective/env
mkdir -p "$w/sanitized"
cd "$w/sanitized"
for mode in address bounds thread; do
    case $mode in
        address) attr=sanitize_address; pass=asan; link=-fsanitize=address;;
        bounds) attr=; pass='function(bounds-checking)'; link=;;
        thread) attr=sanitize_thread; pass=tsan; link=-fsanitize=thread;;
    esac
    for unit in observer_replay replay_row; do
        sed -E "/^define /s/ \\{$/ $attr {/" "$w/$unit.ll" | opt -S -passes="$pass" -o "$unit-$mode.ll"
        llc -relocation-model=pic -function-sections -data-sections -filetype=obj "$unit-$mode.ll" -o "$unit-$mode.o"
    done
    clang-19 $link -Wl,--gc-sections,-Map,"$e/$mode.map" observer_replay-"$mode".o replay_row-"$mode".o "$w/runtime.o" -o "$mode"
    sed -n '/^define .*desktop_matches(/,/^}/p' observer_replay-"$mode".ll | rg -o '(__asan_report_[a-z0-9]+|__tsan_[a-z0-9]+|llvm.trap)' | sort | uniq -c >"$e/$mode-sites.txt" || test "$mode" = bounds
    cp "$w/perspective/traced/window.log" app.stdout
    status=0
    "./$mode" 1 1 192 96 <"$w/resized.rgb" >"$e/$mode.log" 2>&1 || status=$?
    echo "$mode exit=$status" | tee -a "$e/instrumentation.txt"
    if [[ $mode != thread ]]; then test "$status" = 0; fi
done
