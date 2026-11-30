#!/usr/bin/env bash
set -euxo pipefail
. build/list_display_modes/env.sh
export ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 TSAN_OPTIONS=halt_on_error=1
for mode in address thread; do
    sed -n '/^define.*@tower.fn.window_list_display_modes(/,/^}/p' "$d/$mode.ll" | grep -E '__asan_report|__tsan_(unaligned_)?(read|write)' > "$ev/$mode-list-instrumentation.txt"
    for driver in dummy x11 wayland; do
        for try in 1 2 3 4 5; do
            export SDL_VIDEO_DRIVER=$driver
            log=$ev/$mode-$driver-$try
            status=0
            timeout 15 "$d/$mode" --list-display-modes >"$log.out" 2>"$log.err" || status=$?
            echo "$status" > "$log.status"
            if test "$status" -eq 0; then cmp "$log.out" "$ev/$driver-list.txt"; break; fi
            if test "$mode" = thread && rg -q 'personality|unexpected memory mapping' "$log.err"; then continue; fi
            break
        done
        test "$status" -eq 0
    done
done
