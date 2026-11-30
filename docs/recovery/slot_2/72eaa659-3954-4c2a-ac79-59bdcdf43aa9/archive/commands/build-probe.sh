#!/bin/bash
set -euo pipefail
: "${W:?private extraction directory}"
cd "$W"
export PATH="/usr/lib/llvm-19/bin:$PATH"
s="$W/sdk"
lib="$s/sdk/usr/x86_64-w64-mingw32"
gcc="$s/sdk/usr/lib/gcc/x86_64-w64-mingw32/12-posix"
printf '%s\n' 'LIBRARY user32.dll' EXPORTS FindWindowA GetClientRect ClientToScreen IsIconic GetWindowThreadProcessId PostMessageA >user32.def
llvm-dlltool -m i386:x86-64 -d user32.def -l user32.lib
LINK=/timestamp:0 "$s/source/bootstrap/linux-x64/towerc" "$W/evidence/commands/window_probe.tower" --jobs 1 --emit exe --target x86_64-w64-windows-gnu --foundation "$s/source/scaffolding/foundation.tower" --sysroot "$lib" --linker lld-link --link "$W/user32.lib" --link "$s/generated/atexit.lib" --link "$lib/lib/libmsvcrt.a" --link "$lib/lib/libkernel32.a" --link "$gcc/libgcc.a" --link "$gcc/libatomic.a" -o "$W/evidence/window_probe.exe"
