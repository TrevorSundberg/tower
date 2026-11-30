#!/bin/bash
set -euo pipefail
D=$PWD/.work; B=$D/build; E=$D/evidence; lib=$D/root/usr/lib/x86_64-linux-gnu
clang-19 -no-pie -fsanitize=thread -Wl,-rpath-link,"$lib" -Wl,-Map,"$E/thread-nonpie.map" "$B/thread.o" "$B/runtime.o" "$D/public/tower-vulkan-window/lib/libSDL3.so.0" "$lib/libvulkan.so.1" -latomic -o "$B/thread-nonpie"
for n in {1..6}; do
    r=thread-nonpie-$n; status=0
    bash "$E/session.sh" "$r" bash "$E/sanitized-run.sh" thread-nonpie "$r" > "$E/$r.driver" 2>&1 || status=$?
    echo "$status" > "$E/$r/status"; if [[ $status == 0 ]]; then exit 0; fi
    rg -q 'personality|unexpected memory mapping' "$E/$r/sanitizer.log" || exit "$status"
done
exit 1
