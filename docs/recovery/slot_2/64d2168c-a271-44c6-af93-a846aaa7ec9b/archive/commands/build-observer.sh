#!/bin/bash
set -eu
export PATH=/usr/lib/llvm-19/bin:$PATH
kit=$PWD/.trial/tools
lib=$kit/usr/x86_64-w64-mingw32/lib
LINK=/timestamp:0 /usr/bin/time -f 'wall=%e user=%U sys=%S peak_kib=%M' bootstrap/linux-x64/towerc scaffolding/examples/vulkan_generated_draw/window_probe.tower --foundation scaffolding/foundation.tower --target x86_64-w64-windows-gnu --emit exe --linker lld-link --sysroot "$kit/usr/x86_64-w64-mingw32" --jobs 1 --link "$kit/SDL3-3.4.20/lib/x64/SDL3.lib" --link "$lib/libwtsapi32.a" --link "$lib/libuser32.a" --link "$lib/libgdi32.a" --link "$lib/libmsvcrt.a" --link "$lib/libkernel32.a" --link "$kit/usr/lib/gcc/x86_64-w64-mingw32/12-posix/libatomic.a" -o "$1"
