#!/bin/bash
set -eu
source "$ENVFILE"
t=$(mktemp -d); trap 'rm -r "$t"' EXIT; cd "$t"
a="$w/fixed/Tower shaders"; s="$w/src/scaffolding"; l="$w/sys/usr/lib/x86_64-linux-gnu"
"$a/towerc" "$s/tests/window_vsync_recording.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower" --emit llvm-optimized --depfile vsync.d -o vsync.ll
llc-19 -relocation-model=pic -function-sections -data-sections -filetype=obj vsync.ll -o vsync.o
x86_64-linux-gnu-ld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 --gc-sections --wrap=main --wrap=vkAcquireNextImageKHR --wrap=vkGetPhysicalDeviceSurfacePresentModesKHR "$SDK/usr/lib/x86_64-linux-gnu/Scrt1.o" vsync.o "$w/fixed-build/runtime.o" "$a/lib/libSDL3.so.0" "$l/libvulkan.so.1" "$l/libatomic.so.1" /lib/x86_64-linux-gnu/libc.so.6 -o vsync
LD_LIBRARY_PATH="$a/lib:$LD_LIBRARY_PATH" ./vsync
