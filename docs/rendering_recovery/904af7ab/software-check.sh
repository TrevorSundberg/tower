#!/usr/bin/env bash
set -euxo pipefail
. .work/paths
ulimit -c 0
sed "s|/usr/lib/x86_64-linux-gnu/libvulkan_lvp.so|$S/libvulkan_lvp.so|" "$W/sys/usr/share/vulkan/icd.d/lvp_icd.x86_64.json" > "$W/lvp.json"
export VK_ICD_FILENAMES=$W/lvp.json
rt=/usr/lib/llvm-19/lib/clang/19/lib/linux
cd /
env LD_PRELOAD="$rt/libclang_rt.asan-x86_64.so:$S/libvulkan_lvp.so" LD_LIBRARY_PATH="$rt:$LD_LIBRARY_PATH" ASAN_OPTIONS=detect_leaks=1 "$L/asan" --frames 95 --push-colors 2643169 5941784 > "$E/software-asan.out" 2> "$E/software-asan.err"
grep -Fx presented_frames=95 "$E/software-asan.out"
for run in 1 2 3 4 5; do
 rc=0
 env LD_PRELOAD="$rt/libclang_rt.tsan-x86_64.so:$S/libvulkan_lvp.so" LD_LIBRARY_PATH="$rt:$LD_LIBRARY_PATH" TSAN_OPTIONS=halt_on_error=1 "$L/tsan-fixed" --frames 95 --push-colors 2643169 5941784 > "$E/software-tsan-$run.out" 2>"$E/software-tsan-$run.err" || rc=$?
 if [[ $rc == 0 ]]; then grep -Fx presented_frames=95 "$E/software-tsan-$run.out"; break; fi
 if ! rg -qi 'personality|incompatible memory layout|unexpected memory mapping' "$E/software-tsan-$run.err"; then exit "$rc"; fi
done
exit "$rc"
