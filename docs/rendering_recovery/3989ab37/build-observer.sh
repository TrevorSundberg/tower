#!/bin/bash
set -eu
# Run from the private parent. Pass the public checkout as argument.
"$1/bootstrap/linux-x64/towerc" evidence/sdl_observer.tower --library --jobs 1 --emit llvm-optimized -o observer.ll
llc-19 -relocation-model=pic -filetype=obj observer.ll -o observer.o
cc -shared observer.o -o observer.so
nm -u observer.so
