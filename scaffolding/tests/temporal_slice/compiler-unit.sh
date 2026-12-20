#!/usr/bin/env bash
# Rebuild a private compiler with a changed UTF-8 unit. Never replace towerc.
set -euo pipefail
root=$(cd "$(dirname "$0")/../../.." && pwd)
p=$(realpath "${1:?private build}")
n=$(realpath "${2:?native Linux x64 build}")
d=$(realpath -ms "${3:?new result directory}")
tc="$n/towerc"
mkdir "$d"
cd "$d"
ln -s "$n/share" share
mkdir captures
cp "$root/scaffolding/compiler/utf8.tower" original.tower
sed 's/first > 244/first > 243/' original.tower > edited.tower
for file in original edited; do
    "$tc" "$file.tower" --jobs 1 --emit foundation -o "$file.foundation"
    "$tc" "$file.tower" --jobs 1 --library --emit object -o "$file.foundation.o"
done
cmp original.foundation.o "$n/tower-compiler-utf8.o"
export SLICE_PAGE_FILTER=1 SLICE_EARLY_EXIT=1 SLICE_SKIP_PREFIX=1 SLICE_RESTART=1
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1 SLICE_GROUPS=1
export SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 SLICE_PATHS=2 SLICE_SPLICE=1
export SLICE_TRAIN=1 SLICE_ONLINE=1 SLICE_FILTER=1 SLICE_RECENT_LENGTH=1
export SLICE_LEARN_DIR="$d/captures" SLICE_NATIVE="$tc" SLICE_LIBRARY=1
unset SLICE_EMIT SLICE_ENTRY SLICE_MODULES BATCH_SLICE SLICE_INSPECT SLICE_SWEEP SLICE_LLVM
unset SLICE_PROBE_GROUPS
if [[ ${4:-} == object ]]; then
    unset SLICE_NATIVE
    export SLICE_EMIT=object SLICE_SEARCH=1 SLICE_COMMUTE=1 SLICE_PROBE_GROUPS=1 SLICE_NULL_EXITS=1 SLICE_ARRAY_READS=1
    "$p/session" original.tower original.foundation.o edited.tower edited.foundation.o \
        original.tower original.foundation.o edited.tower edited.foundation.o edited.tower edited.foundation.o > replay.log
else
    "$p/session" original.tower original.foundation edited.tower edited.foundation \
        original.tower original.foundation edited.tower edited.foundation edited.tower edited.foundation > replay.log
    grep '^native_builds=4 native_reused=1 ' replay.log
fi
cmp edited.foundation.o accepted.o
grep "^recordings=1 .* histories=2 unresolved=0 " replay.log
link_compiler() (
    cd "$n"
    "$root/bootstrap/linux-x64/towerc" --jobs 1 --link-executable \
        -Wl,--export-dynamic-symbol=work_thread_entry -Wl,--export-dynamic-symbol=backend_register_targets \
        -Wl,--export-dynamic-symbol=backend_thread_entry tower-driver.o tower-shader-emission.o \
        tower-compiler-{parser-nodes,parser-format,parser-integration,template-build,syntax-host}.o \
        tower-shared-graph-components.o tower-compiler-{semantics,frontend-units,entities}.o \
        tower-shared-lifecycle.o tower-compiler-legacy.o runtime-legacy-storage.o "$1" \
        tower-compiler-{bytes,interpreter}.o tower-backend-native.o backend_registry_runtime.o \
        tower-backend-{linker,macho,cli-linker,hosted-elf}.o -o "$2" \
        -Wl,-rpath,/usr/lib/llvm-19/lib libtower-compiler-memory.a /usr/lib/llvm-19/lib/libLLVM.so.1 -ldl
)
link_compiler "$d/original.foundation.o" "$d/base"
cmp base "$tc"
link_compiler "$d/edited.foundation.o" "$d/direct"
link_compiler "$d/accepted.o" "$d/replayed"
cmp direct replayed
printf 'import tower;\n// \364\200\200\200\nprint(9);\n' > boundary.tower
./base boundary.tower --jobs 1 --emit object -o boundary.o
for compiler in direct replayed; do
    rc=0
    "./$compiler" boundary.tower --jobs 1 --emit object -o "$compiler.o" 2> "$compiler.error" || rc=$?
    test "$rc" = 1
    grep -F 'No token rule matches source' "$compiler.error"
done
cmp direct.error replayed.error
printf 'import tower; print(9);\n' > smoke.tower
./replayed smoke.tower --jobs 1 --emit exe -o smoke
test "$(./smoke)" = 9

if [[ ${4:-} == object ]]; then exit 0; fi
# Two known replayable mutations from the 55400..55999 coverage sweep.
# These private compiler variants are test artifacts only.
mkdir hot
for value in 55748 55959; do
    sed "s/scalar >= 55296/scalar >= $value/" original.tower > "$value.tower"
    "$tc" "$value.tower" --jobs 1 --emit foundation -o "$value.foundation"
    "$tc" "$value.tower" --jobs 1 --library --emit object -o "$value.foundation.o"
done
SLICE_PATHS=1 SLICE_LEARN_DIR="$d/hot" "$p/session" original.tower original.foundation \
    55748.tower 55748.foundation 55959.tower 55959.foundation original.tower original.foundation \
    55748.tower 55748.foundation 55748.tower 55748.foundation > hot.log
grep '^accepted=5 cancelled=0 refused=0 switched=0 ' hot.log
grep '^recordings=0 .* histories=1 unresolved=0 ' hot.log
grep '^native_builds=5 native_reused=1 ' hot.log
test "$(grep -c '^path=0 cancel=0 ops=[1-9][0-9]* writes=6 visible=6 ' hot.log)" = 4
cmp accepted.o 55748.foundation.o
link_compiler "$d/55748.foundation.o" "$d/hot-direct"
link_compiler "$d/accepted.o" "$d/hot-replay"
cmp hot-direct hot-replay
if cmp -s base hot-replay; then exit 1; fi
./hot-replay smoke.tower --jobs 1 --emit exe -o hot-smoke
test "$(./hot-smoke)" = 9

# The empty edge of a read-only lookup returns null. The old run rejected
# 55449 because a later unsuccessful search inspected the original slot.
mkdir lookups
args=()
for value in 55449 55544 55553 55575 55584 55669 55682 55748 55855 55959 55965; do
    if [[ $value != 55748 && $value != 55959 ]]; then
        sed "s/scalar >= 55296/scalar >= $value/" original.tower > "$value.tower"
        "$tc" "$value.tower" --jobs 1 --emit foundation -o "$value.foundation"
        "$tc" "$value.tower" --jobs 1 --library --emit object -o "$value.foundation.o"
    fi
    args+=("$value.tower" "$value.foundation")
done
SLICE_COMMUTE=1 SLICE_NULL_EXITS=1 SLICE_PATHS=1 BATCH_SLICE=1 SLICE_LEARN_DIR="$d/lookups" \
    "$p/session" original.tower original.foundation "${args[@]}" original.tower original.foundation \
    55449.tower 55449.foundation 55449.tower 55449.foundation > lookups.log
grep '^null_exits=[1-9]' lookups.log
grep '^accepted=[1-9][0-9]* cancelled=[1-9][0-9]* refused=0 switched=0 ' lookups.log
grep '^recordings=0 .* histories=1 unresolved=0 ' lookups.log
cmp accepted.o 55449.foundation.o
link_compiler "$d/55449.foundation.o" "$d/lookup-direct"
link_compiler "$d/accepted.o" "$d/lookup-replay"
cmp lookup-direct lookup-replay
./lookup-replay smoke.tower --jobs 1 --emit exe -o lookup-smoke
test "$(./lookup-smoke)" = 9

# Independent visits cross an occupied probe and its producer. Exercise
# transitions between different destinations, undo and an identical edit.
mkdir collisions
args=()
for value in 55424 55427 55428 55429 55433 55434 55443 55446 55447 55999; do
    sed "s/scalar >= 55296/scalar >= $value/" original.tower > "$value.tower"
    "$tc" "$value.tower" --jobs 1 --emit foundation -o "$value.foundation"
    "$tc" "$value.tower" --jobs 1 --library --emit object -o "$value.foundation.o"
    args+=("$value.tower" "$value.foundation")
done
SLICE_COMMUTE=1 SLICE_NULL_EXITS=1 SLICE_PROBE_GROUPS=1 SLICE_PATHS=1 BATCH_SLICE=1 \
    SLICE_LEARN_DIR="$d/collisions" "$p/session" original.tower original.foundation \
    "${args[@]}" original.tower original.foundation 55424.tower 55424.foundation \
    55424.tower 55424.foundation > collisions.log
grep '^accepted=[1-9][0-9]* cancelled=[1-9][0-9]* refused=0 switched=0 ' collisions.log
grep '^recordings=0 .* histories=1 unresolved=0 ' collisions.log
cmp accepted.o 55424.foundation.o
link_compiler "$d/55424.foundation.o" "$d/collision-direct"
link_compiler "$d/accepted.o" "$d/collision-replay"
cmp collision-direct collision-replay
./collision-replay smoke.tower --jobs 1 --emit exe -o collision-smoke
test "$(./collision-smoke)" = 9
