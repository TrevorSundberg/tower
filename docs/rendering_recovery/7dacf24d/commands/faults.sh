#!/usr/bin/env bash
set -euo pipefail
source build/probe/env
root=$PWD/scaffolding
tc=$PWD/bootstrap/linux-x64/towerc
"$tc" "$d/faults.tower" --library --emit llvm-optimized --jobs 1 --bedrock "$root/bedrock.tower" --foundation "$root/foundation.tower" -o "$d/faults.ll"
llc -relocation-model=pic -function-sections -data-sections -filetype=obj "$d/faults.ll" -o "$d/faults.o"
mapfile -t wraps < <(nm --defined-only -g --format=posix "$d/faults.o" | sed -n 's/^__wrap_\([^ ]*\) T .*/-Wl,--wrap=\1/p')
clang-19 -Wl,--gc-sections,--wrap=main,--defsym=__wrap_main=bundle_main,-Map,"$d/evidence/faults.map" "${wraps[@]}" "$d"/native/{candidate,runtime}.o "$d/faults.o" "$d/deps/libSDL3.so.0" "$d/deps/usr/lib/x86_64-linux-gnu/libvulkan.so.1" -lm -latomic -o "$d/native/faults"
for fault in none create-submit create-acquire reset-submit reject-submit wait-acquire wait-submit reset-acquire; do
    status=0
    FENCE_FAULT=$fault "$d/run-local" faults trace-split-fence "fault-$fault" || status=$?
    report="$d/evidence/fault-$fault"
    if [[ $fault == none ]]; then
        test "$status" = 0
        cmp "$d/evidence/base-warm/sha256" "$report/sha256"
    else
        test "$status" = 1
        test "$(cat "$report/bytes")" = 0
        grep -Fx "$fault" "$report/stdout"
    fi
    diff -u <(sed -n 's/^created=//p' "$report/stdout" | sort) <(sed -n 's/^destroyed=//p' "$report/stdout" | sort)
    if [[ $fault == wait-submit ]]; then
        awk '/^submit_wait_result=-1$/ {failed=1} /^retirement=0$/ && failed {ready=1} /^destroyed=/ && !ready {exit 1} END {if (!ready) exit 1}' "$report/stdout"
    fi
done
