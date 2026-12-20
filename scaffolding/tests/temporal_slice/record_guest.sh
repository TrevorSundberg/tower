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
"$n/towerc" "$t/$guest.tower" --jobs 1 --library --emit llvm -o "$d/word.ll"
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
"$p/generate" "$d" binary "$corpus"
export LC_ALL=C SLICE_INDEXED=1 SLICE_AUDIT=1
unset SINGLE_STEP TRACE_SLICE SLICE_SCALAR SLICE_BATCH_WRITES BATCH_SLICE SLICE_REBIND SLICE_COVERAGE SLICE_REQUIRE_VISIT SLICE_SWEEP SLICE_INSPECT
printf '%s\0' *.bin | xargs -0 -P "${TOWER_BUILD_JOBS:-4}" -n 1 bash -c '
    ./ordinary "$1" --jobs 1 --emit foundation -o "${1%.bin}.cold"
' --
args=()
for file in *.bin; do args+=("$file" "${file%.bin}.cold"); done
test "${#args[@]}" = 4096
