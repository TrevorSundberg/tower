#!/usr/bin/env bash
set -euxo pipefail
. build/list_display_modes/env.sh
tc=bootstrap/linux-x64/towerc
opts=(--target x86_64-unknown-linux-gnu --jobs 1 --foundation "$PWD/scaffolding/foundation.tower")
"$tc" scaffolding/tools/instrument_llvm.tower --library --emit object "${opts[@]}" -o "$d/instrument.o"
llvm-extract-19 --delete --func=main --func=guest_runtime_start -S bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$d/guest.ll"
clang-19 -O1 -c "$d/guest.ll" -o "$d/guest.o"
"$tc" --link-executable "$d/instrument.o" --link "$d/guest.o" --link /usr/lib/llvm-19/lib/libLLVM.so --sysroot / -o "$d/instrument"
"$tc" scaffolding/examples/tower_vulkan_window.tower --emit llvm "${opts[@]}" -o "$d/window.ll"
for mode in address thread; do
    "$d/instrument" "$mode" "$d/window.ll" "$d/$mode.ll"
    clang-19 -O1 -c "$d/$mode.ll" -o "$d/$mode.o"
    clang-19 "-fsanitize=$mode" "$d/$mode.o" "$d/runtime.o" "$lib/libvulkan.so.1" "$sdl" -latomic -Wl,-Map,"$ev/$mode.map" -o "$d/$mode"
    nm "$d/$mode" | rg 'window_list_display_modes|readback_format_decimal' > "$ev/$mode-symbols.txt"
done
