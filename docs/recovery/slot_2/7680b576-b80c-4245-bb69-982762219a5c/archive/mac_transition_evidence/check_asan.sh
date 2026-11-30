#!/usr/bin/env bash
set -exuo pipefail
root=$PWD
work=$(cd "$(dirname "$0")" && pwd)
cd "$work"
tc=$root/bootstrap/linux-x64/towerc
common=(--target x86_64-unknown-linux-gnu --foundation "$root/scaffolding/foundation.tower" --jobs 1)
"$tc" "$root/scaffolding/tools/instrument_llvm.tower" "${common[@]}" --library -o instrument_llvm.o
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_reallocate,tower_deallocate,tower_print "$root/bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll" -o tools-runtime.bc
clang-19 -O1 -c tools-runtime.bc -o tools-runtime.o
clang-19 instrument_llvm.o tools-runtime.o /usr/lib/llvm-19/lib/libLLVM.so -o instrument_llvm
"$tc" "$root/scaffolding/examples/macos_window/transition_observer.tower" "${common[@]}" --library --emit llvm -o observer.ll
"$tc" replay.tower "${common[@]}" --emit llvm -o replay.ll
for unit in observer replay; do
    ./instrument_llvm address "$unit.ll" "$unit-asan.ll"
    clang-19 -O1 -c "$unit-asan.ll" -o "$unit-asan.o"
done
llvm-nm-19 -u observer-asan.o | grep __asan_report
clang-19 -Wl,--wrap=usleep -fsanitize=address observer-asan.o replay-asan.o -o replay-asan
export ASAN_OPTIONS=detect_leaks=1:halt_on_error=1:exitcode=77
for run in cases/*/*; do
    (cd "$run"; : >app.stdout; : >app.stderr
     result=0
     style=${run#cases/}
     "$work/replay-asan" "${style%/*}" "${run##*/}" >asan.log 2>&1 || result=$?
     echo "$result" >asan.exit; test "$result" = "$(cat observer.exit)")
done
