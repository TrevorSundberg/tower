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
status=0
FENCE_FAULT=create-resize "$d/run-local" faults generated-draw fault-create-resize || status=$?
report="$d/evidence/fault-create-resize"
test "$status" = 1
grep -Fx create-resize "$report/stdout"
test "$(grep -c '^submitted=' "$report/stdout")" = 6
test "$(grep -c '^destroyed=' "$report/stdout")" = 2
test "$(grep -c '^checked_frame=' "$report/stdout")" = 6
diff -u <(sed -n 's/^created=//p' "$report/stdout" | sort) <(sed -n 's/^destroyed=//p' "$report/stdout" | sort)
test "$(sed -n 's/^destroyed=//p' "$report/stdout" | tail -1)" = "$(sed -n 's/^submitted=//p' "$report/stdout" | tail -1)"
