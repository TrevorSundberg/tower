#!/usr/bin/env bash
set -euo pipefail
source build/qualification/env
root=$PWD/scaffolding
tc=$PWD/bootstrap/linux-x64/towerc
"$tc" "$d/faults.tower" --library --emit llvm-optimized --jobs 1 --bedrock "$root/bedrock.tower" --foundation "$root/foundation.tower" -o "$d/faults.ll"
opt -passes=internalize,globaldce -internalize-public-api-list=__wrap_vkCreateFence,__wrap_vkDestroyFence,__wrap_vkResetFences,__wrap_vkWaitForFences,__wrap_vkDeviceWaitIdle,__wrap_vkAcquireNextImageKHR,__wrap_vkQueueSubmit,__wrap_vkCmdUpdateBuffer "$d/faults.ll" -o "$d/faults.bc"
llc -relocation-model=pic -function-sections -data-sections -filetype=obj "$d/faults.bc" -o "$d/faults.o"
mapfile -t wraps < <(nm --defined-only -g --format=posix "$d/faults.o" | sed -n 's/^__wrap_\([^ ]*\) T .*/-Wl,--wrap=\1/p')
clang-19 -Wl,--gc-sections,--wrap=main,--defsym=__wrap_main=bundle_main,-Map,"$d/evidence/faults.map" "${wraps[@]}" "$d"/native/{candidate,runtime}.o "$d/faults.o" "$d/deps/libSDL3.so.0" "$d/deps/usr/lib/x86_64-linux-gnu/libvulkan.so.1" -lm -latomic -o "$d/native/faults"
for fault in none create-submit create-acquire reset-submit reject-acquire reject-submit wait-acquire wait-submit reset-acquire; do
    status=0
    FENCE_FAULT=$fault "$d/run-local" faults generated-draw "fault-$fault" || status=$?
    report="$d/evidence/fault-$fault"
    if [[ $fault == none ]]; then
        test "$status" = 0
        cmp "$d/evidence/warm-base/sha256" "$report/sha256"
    else
        test "$status" = 1
        test "$(cat "$report/bytes")" = 0
        grep -Fx "$fault" "$report/stdout"
    fi
    diff -u <(sed -n 's/^created=//p' "$report/stdout" | sort) <(sed -n 's/^destroyed=//p' "$report/stdout" | sort)
    if [[ $fault == wait-submit ]]; then
        awk '/^wait-submit$/ {failed=1} /^retirement=0$/ && failed {ready=1} /^destroyed=/ && !ready {exit 1} END {if (!ready) exit 1}' "$report/stdout"
    fi
done
FENCE_FAULT=none "$d/run-local" faults generated-draw-shared-fence fault-shared
for mode in none shared; do
    file="$d/evidence/fault-$mode/stdout"
    cmp "$d/evidence/warm-base/sha256" "$d/evidence/fault-$mode/sha256"
    test "$(grep -c '^submitted=' "$file")" = 12
    test "$(grep -c '^acquired=' "$file")" = 12
    test "$(grep -c '^retirement=0$' "$file")" = 2
    # Only the two packet initializations and the seed initialization on frame zero.
    test "$(grep -c '^update_offset=' "$file")" = 3
    paste <(sed -n 's/^acquired=//p' "$file") <(sed -n 's/^submitted=//p' "$file") >"$d/evidence/fault-$mode/handles"
    if [[ $mode == none ]]; then
        test "$(grep -c '^created=' "$file")" = 3
        awk 'NR==1 {first=$2} "h"$2!="h"first || "h"$1=="h"$2 {exit 1}' "$d/evidence/fault-$mode/handles"
        test "$(sed -n 's/^destroyed=//p' "$file" | tail -1)" = "$(sed -n 's/^submitted=//p' "$file" | tail -1)"
    else
        test "$(grep -c '^created=' "$file")" = 2
        awk '"h"$1!="h"$2 {exit 1}' "$d/evidence/fault-$mode/handles"
    fi
done
