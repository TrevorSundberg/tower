#!/bin/bash
set -euxo pipefail
. build/startup_display/env.sh
export ASAN_OPTIONS=detect_leaks=1:halt_on_error=1 TSAN_OPTIONS=halt_on_error=1
for mode in address thread; do
    for operation in desktop exclusive missing; do
        args=(--display 2 --desktop --frames 8); expected=0
        if [[ $operation = exclusive ]]; then args=(--exclusive 800 600 60 1 --display 2 --frames 8); fi
        if [[ $operation = missing ]]; then args=(--display 4294967295 --desktop --frames 1); expected=1; fi
        for try in {1..8}; do
            status=0; output="$ev/$mode-$operation-$try"
            timeout 12 env LD_PRELOAD="$lib/libvulkan_lvp.so" "$d/$mode" "${args[@]}" >"$output.out" 2>"$output.err" || status=$?
            echo "$status" > "$output.status"
            if [[ $mode = thread ]] && grep -Eq 'personality|unexpected memory mapping' "$output.err"; then continue; fi
            break
        done
        test "$status" -eq "$expected"
        if grep -E 'WARNING: ThreadSanitizer|ERROR: (AddressSanitizer|LeakSanitizer)' "$output.err"; then exit 1; fi
        if [[ $expected = 0 ]]; then grep -qx 'presented_frames=8' "$output.out"; else grep -qx 'requested display ID unavailable' "$output.out"; fi
    done
done
