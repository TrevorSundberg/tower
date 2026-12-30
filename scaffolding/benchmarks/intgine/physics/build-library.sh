#!/usr/bin/env bash
# Run inside a detached Tower checkout containing the physics source directory.
set -euo pipefail
root=${TOWER_ROOT:-$(git rev-parse --show-toplevel)}
src=${SPRING_SOURCES:-$root/scaffolding}
out=${1:?pass an output directory}
mkdir -p "$out"
out=$(cd "$out" && pwd)
cd "$out"
tc=("${TOWERC:-$root/bootstrap/linux-x64/tower}" --library --jobs 1 --target x86_64-pc-windows-msvc --cc clang-19 --bedrock "$src/bedrock.tower" --foundation "$src/foundation.tower")
"${tc[@]}" "$src/benchmarks/intgine/physics/spring_library.tower" --emit object --raw-ir library.raw.ll --optimized-ir library.opt.ll -o library.obj
opt-19 -passes='internalize,globaldce' -internalize-public-api-list=tower_allocate,tower_deallocate,tower_trap,platform_write \
    "$root/bootstrap/linux-x64/share/tower/runtime-windows-x64.ll" -S -o runtime.ll
clang-19 --target=x86_64-pc-windows-msvc -Xclang -triple -Xclang x86_64-pc-windows-msvc -O2 -c runtime.ll -o runtime.obj
(printf 'LIBRARY KERNEL32.dll\nEXPORTS\n'; llvm-nm-19 -u library.obj runtime.obj | awk '$1=="U" && $2~/^[A-Z]/ {print $2}' | sort -u) > kernel32.def
printf 'LIBRARY ucrtbase.dll\nEXPORTS\nabort\nfree\nmalloc\nmemset\nrealloc\n' > ucrtbase.def
for lib in kernel32 ucrtbase; do llvm-dlltool-19 -m i386:x86-64 -d "$lib.def" -l "$lib.lib"; done
"${LLD_LINK:-lld-link-19}" /dll /noentry /nodefaultlib /machine:x64 /brepro /noimplib \
    /export:spring_pool_open /export:spring_pool_close /export:spring_pool_step /export:spring_pool_trace \
    /export:work_windows_entry /out:spring_pair.dll library.obj runtime.obj kernel32.lib ucrtbase.lib
llvm-readobj-19 --coff-imports --coff-exports spring_pair.dll > imports.txt
llvm-objdump-19 -dr library.obj > library.asm
sha256sum spring_pair.dll library.obj library.raw.ll library.opt.ll
