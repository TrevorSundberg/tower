#!/bin/bash
set -eu
export PATH=/usr/lib/llvm-19/bin:$PATH
src="$1"
bootstrap/linux-x64/towerc ".trial/$src.tower" ${library_flag---library} --jobs 1 --foundation scaffolding/foundation.tower --emit llvm -o ".trial/$src.ll"
sed '/^define /s/ {/ sanitize_address {/' ".trial/$src.ll" >".trial/$src.attr.ll"
opt -S -passes=asan ".trial/$src.attr.ll" -o ".trial/$src.asan.ll"
llc -filetype=obj -relocation-model=pic ".trial/$src.asan.ll" -o ".trial/$src.o"
clang -ffunction-sections -c bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o .trial/host-runtime.o
objcopy --weaken-symbol main .trial/host-runtime.o
clang -Wl,--gc-sections -fsanitize=address ".trial/$src.o" .trial/host-runtime.o -lm -o ".trial/$src"
