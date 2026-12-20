#!/usr/bin/env bash
# Compile one ordinary binary guest with and without the same tracing pass
# used on the compiler. Give every proposal a fresh native oracle.
set -euo pipefail
export PATH="${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin:$PATH"
t=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "${1:?private build}")
n=$(realpath "${2:?native build}")
d=$(realpath -ms "${3:?new comparison directory}")
mkdir "$d"
"$n/towerc" "$t/word_guest.tower" --jobs 1 --library --emit llvm -o "$d/word.ll"
opt -passes='default<O1>,function(scalarizer)' -vectorize-loops=false -vectorize-slp=false "$d/word.ll" -o "$d/word.bc"
"$p/transform" "$d/word.bc" "$d/guest.bc"
opt -passes=verify "$d/guest.bc" -disable-output
llc -filetype=obj -relocation-model=pic "$d/guest.bc" -o "$d/traced.o"
llvm-objcopy --redefine-sym=main=guest_main "$d/traced.o" "$d/guest.o"
llc -filetype=obj -relocation-model=pic "$d/word.bc" -o "$d/ordinary.o"
support=("$n/tower-compiler-utf8.o" "$n/tower-compiler-bytes.o" "$n/libtower-compiler-memory.a")
clang -fuse-ld=lld "$d/ordinary.o" "${support[@]}" -o "$d/ordinary"
clang -fuse-ld=lld "$d/guest.o" "$p/runtime.o" "${support[@]}" -lLLVM-19 -o "$d/session"
cd "$d"
"$p/generate" "$d" binary words
export LC_ALL=C SLICE_INDEXED=1 SLICE_AUDIT=1
unset SLICE_LIVE_ARMS BATCH_SLICE SLICE_REBIND SLICE_COVERAGE SLICE_REQUIRE_VISIT SLICE_SWEEP SLICE_INSPECT
printf '%s\0' *.bin | xargs -0 -P "${TOWER_BUILD_JOBS:-4}" -n 1 bash -c '
    ./ordinary "$1" --jobs 1 --emit foundation -o "${1%.bin}.cold"
' --
status=0
./session 0000.bin initial.out 0001.bin 0001.cold > fixed.log || status=$?
test "$status" = 1
grep -F 'proposals=1 accepted=0 cancelled=0 refused=1' fixed.log
cmp initial.out 0000.cold
export SLICE_REBIND=1
status=0
./session 0000.bin initial.out 0001.bin 0001.cold > no-arms.log || status=$?
test "$status" = 1
grep -qF "detail=46 " no-arms.log
export SLICE_LIVE_ARMS=1
SLICE_INSPECT="$d/switch.html" ./session 0000.bin initial.out 0001.bin 0001.cold > switch.log
cmp initial.out 0000.cold
grep -F 'choice_reads=1' switch.log
grep -F 'writes=0' switch.log
grep -qF "computed_selects=2" switch.log
grep -qF "Computed select" switch.html
grep -qF "Reused immutable literals " switch.html
SLICE_INSPECT="$d/select.html" ./session 0000.bin initial.out 0004.bin 0004.cold > select.log
grep -qF "Integer select" select.html
cmp initial.out 0000.cold
args=()
for file in *.bin; do args+=("$file" "${file%.bin}.cold"); done
test "${#args[@]}" = 4096
BATCH_SLICE=1 ./session 0000.bin initial.out "${args[@]}" > replay.log
cmp initial.out 0000.cold
grep -F "proposals=2715 accepted=2528 cancelled=187 refused=0 noops=188 changed=2527" replay.log
test "$(stat -c %s 0000.cold)" = 32
head -5 replay.log
tail -4 replay.log
