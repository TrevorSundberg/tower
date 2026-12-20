#!/usr/bin/env bash
# Check a wraparound probe against an uninstrumented guest.
set -euo pipefail
export PATH="${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin:$PATH"
t=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "${1:?private build}")
n=$(realpath "${2:?native build}")
d=$(realpath -ms "${3:?new comparison directory}")
mkdir "$d"
"$n/towerc" "$t/probe_guest.tower" --jobs 1 --library --emit llvm -o "$d/word.ll"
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
"$p/generate" "$d" binary probes
unset SLICE_EXTEND SLICE_RESTART SLICE_PROBES SLICE_INDEXED SLICE_REBIND SLICE_INSPECT SLICE_SWEEP SLICE_COVERAGE BATCH_SLICE SLICE_SKIP_PREFIX SLICE_EARLY_EXIT
export SLICE_AUDIT=1
for file in *.bin; do ./ordinary "$file" --jobs 1 --emit foundation -o "${file%.bin}.cold"; done
status=0
./session 0000.bin initial.out 0001.bin 0001.cold > fixed.log || status=$?
test "$status" = 1
grep -F 'proposals=1 accepted=0 cancelled=0 refused=1' fixed.log
cmp initial.out 0000.cold
export SLICE_PROBES=1
SLICE_INSPECT="$d/loop.html" ./session 0000.bin initial.out 0001.bin 0001.cold > jump.log
grep -qF 'Probe convergence' loop.html
./session 0000.bin initial.out 000{1,2,3,4,5,0,0}.{bin,cold} > replay.log
cmp initial.out 0000.cold
grep -F "proposals=7 accepted=7 cancelled=0 refused=0 noops=1 changed=6" replay.log
grep -F "writes=6 " replay.log
BATCH_SLICE=1 ./session 0000.bin initial.out 000{0,1,2,3,4,5,0,0}.{bin,cold} > batch.log
grep -F "proposals=11 accepted=10 cancelled=1 refused=0 noops=3 changed=8" batch.log
grep -F "writes=8 " batch.log
for i in 6 7 8 9; do
    status=0
    ./session 0000.bin initial.out "000$i.bin" "000$i.cold" > "$i.log" || status=$?
    test "$status" = 1
    grep -F 'proposals=1 accepted=0 cancelled=0 refused=1' "$i.log"
done
grep -qF 'detail=2 ' 8.log
for i in 6 7 9; do grep -qF 'detail=133 ' "$i.log"; done

# A start past the recorded suffix can land directly on an independently
# proven empty slot. Check the exit offset, not just the edited high byte.
export SLICE_INDEXED=1 SLICE_RESTART=1
SLICE_INSPECT="$d/restart.html" ./session 0000.bin initial.out 0007.bin 0007.cold > restart.log
grep -qF 'Probe exit' restart.html
grep -F 'ready=1 same=1' restart.log
BATCH_SLICE=1 ./session 0000.bin initial.out 000{0,7,7,1,7,5,0,0}.{bin,cold} > restart-batch.log
cmp initial.out 0000.cold
grep -F 'proposals=11 accepted=10 cancelled=1 refused=0 noops=4 changed=7' restart-batch.log
for i in 6 8 9; do
    status=0
    SLICE_INSPECT="$d/decline-$i.html" ./session 0000.bin initial.out "000$i.bin" "000$i.cold" > "restart-$i.log" || status=$?
    test "$status" = 1
    grep -F 'proposals=1 accepted=0 cancelled=0 refused=1' "restart-$i.log"
done
grep -qF 'detail=2 ' restart-8.log
grep -qF "different branch" decline-8.html
grep -qF "The proposed offset has no reuse proof" decline-6.html
for i in 6 9; do grep -qF 'detail=129 ' "restart-$i.log"; done

./session 0000.bin initial.out 0011.bin 0011.cold > isolated.log
grep -qF "ready=1 same=1" isolated.log
# A simultaneous store can occupy the newly selected empty slot. Each
# address passes in isolation, but publishing the pair would be stale.
status=0
SLICE_INSPECT="$d/collision.html" ./session 0000.bin initial.out 0010.bin 0010.cold > collision.log || status=$?
test "$status" = 1
grep -F 'proposals=1 accepted=0 cancelled=0 refused=1' collision.log
grep -qF 'detail=130 old=64 new=32' collision.log
grep -qF "Two accesses now share a slot" collision.html
grep -qF "Discarded byte" collision.html
grep -qF "64 → 32" collision.html
grep -qF "16 → 32" collision.html
cmp initial.out 0000.cold

# The new start skips a changed null test. Revisiting it with the same
# null value must refuse, even though only the starting position changed.
mkdir visits
"$p/generate" visits binary visits
args=()
for file in visits/*.bin; do
    ./ordinary "$file" --jobs 1 --emit foundation -o "${file%.bin}.cold"
    args+=("$file" "${file%.bin}.cold")
done
status=0
SLICE_COVERAGE=1 ./session 0000.bin initial.out "${args[@]}" > original.log || status=$?
test "$status" = 3
grep -F 'proposals=2048 accepted=1462 cancelled=0 refused=586' original.log
export SLICE_SKIP_PREFIX=1
BATCH_SLICE=1 ./session 0000.bin initial.out "${args[@]}" > visits.log
grep -F 'proposals=2715 accepted=2528 cancelled=187 refused=0' visits.log
status=0
SLICE_COVERAGE=1 ./session 0000.bin initial.out visits/0006.{bin,cold} 0008.{bin,cold} \
    visits/0006.{bin,cold} 0000.{bin,cold} > revisit.log || status=$?
test "$status" = 3
grep -F 'detail=137 ' revisit.log
grep -F 'proposals=4 accepted=3 cancelled=0 refused=1 noops=1' revisit.log
status=0
SLICE_INSPECT="$d/reachable.html" ./session 0000.bin initial.out 0008.{bin,cold} > reachable.log || status=$?
test "$status" = 1
grep -qF 'Probe visit reachability' reachable.html
grep -qF 'now exits early' reachable.html
cmp initial.out 0000.cold

# Preserve the first reachable zero across simultaneous changes to both
# previously occupied positions. Only the selected exit may escape.
export SLICE_EARLY_EXIT=1
SLICE_INSPECT="$d/early.html" ./session 0000.bin initial.out 0008.{bin,cold} > early.log
grep -qF 'Selected probe exit' early.html
grep -qF 'First reachable empty slot' early.html
grep -qF "New empty slot 0" early.html
grep -qF "Earlier exit precedes slot 1" early.html
grep -qF "Exit early at byte 0" early.html
mkdir exits
"$p/generate" exits binary exits
args=()
for file in exits/*.bin; do
    ./ordinary "$file" --jobs 1 --emit foundation -o "${file%.bin}.cold"
    args+=("$file" "${file%.bin}.cold")
done
BATCH_SLICE=1 ./session 0000.bin initial.out "${args[@]}" > exits.log
grep -F 'proposals=2715 accepted=2528 cancelled=187 refused=0' exits.log
cmp initial.out 0000.cold
# Early exits must not bypass address validation or alias checks.
for i in 0006 0009 0010; do
    status=0
    ./session 0000.bin initial.out "$i.bin" "$i.cold" > "negative-$i.log" || status=$?
    test "$status" = 1
    grep -qF 'proposals=1 accepted=0 cancelled=0 refused=1' "negative-$i.log"
done
grep -qF 'detail=129 ' negative-0006.log
grep -qF 'detail=129 ' negative-0009.log
grep -qF 'detail=130 ' negative-0010.log

# Record slot 1 empty. The first edit fills it but exits at slot 0.
# Removing that exit alone would require growing past the recorded end.
# Refuse growth, retain the accepted revision and allow undo.
SLICE_INSPECT="$d/terminal.html" ./session 0012.bin initial.out 0008.{bin,cold} > terminal.log
grep -qF 'Skipped occupied terminal.' terminal.html
grep -qF 'Exit early at byte 0' terminal.html
status=0
SLICE_COVERAGE=1 ./session 0012.bin initial.out 000{8,0,8}.{bin,cold} 0012.{bin,cold} > restore.log || status=$?
test "$status" = 3
grep -F 'detail=140 ' restore.log
grep -F 'proposals=4 accepted=3 cancelled=0 refused=1 noops=1 changed=2' restore.log
grep -qF 'ready=1 same=1 ops=0 blocks=0 bytes=0' restore.log
cmp initial.out 0012.cold

# Same binary edits as exits.log, starting one slot earlier. The guard
# must resume after slot 1, or restart directly in another known hole.
status=0
SLICE_COVERAGE=1 BATCH_SLICE=1 ./session 0012.bin initial.out "${args[@]}" > short.log || status=$?
test "$status" = 3
grep -F 'proposals=2715 accepted=1447 cancelled=97 refused=1171' short.log
export SLICE_EXTEND=1
BATCH_SLICE=1 ./session 0012.bin initial.out "${args[@]}" > extended.log
grep -F 'proposals=2715 accepted=2528 cancelled=187 refused=0' extended.log
cmp initial.out 0012.cold
SLICE_INSPECT="$d/extend.html" ./session 0012.bin initial.out 0000.{bin,cold} > extend.log
grep -qF 'Continue to proven empty byte offset 16' extend.html
SLICE_INSPECT="$d/outside.html" ./session 0012.bin initial.out 0007.{bin,cold} > outside.log
grep -qF 'Restart at proven empty byte offset 32' outside.html

# Only the store changes after extension. Its new address blocks the
# next slot even though the start and terminal predicate stayed put.
printf '\005\002\000\003\016' > occupied.bin
./ordinary occupied.bin --jobs 1 --emit foundation -o occupied.cold
status=0
SLICE_COVERAGE=1 ./session 0012.bin initial.out 0000.{bin,cold} occupied.{bin,cold} \
    0000.{bin,cold} 0012.{bin,cold} > blocked.log || status=$?
test "$status" = 3
grep -F 'detail=145 old=16 new=16' blocked.log
grep -F 'proposals=4 accepted=3 cancelled=0 refused=1 noops=1 changed=2' blocked.log
grep -qF 'ready=1 same=1 ops=0 blocks=0 bytes=0' blocked.log
cmp initial.out 0012.cold
for i in 0006 0009 0010; do
    status=0
    ./session 0012.bin initial.out "$i.bin" "$i.cold" > "outside-$i.log" || status=$?
    test "$status" = 1
    grep -qF 'detail=145 ' "outside-$i.log"
    cmp initial.out 0012.cold
done

# No occupied prefix or earlier choice exists for a one-visit recording.
printf '\001\010\004\003\014' > one.bin
./ordinary one.bin --jobs 1 --emit foundation -o one.cold
./session one.bin initial.out 0003.{bin,cold} 0007.{bin,cold} one.{bin,cold} > one.log
grep -F 'proposals=3 accepted=3 cancelled=0 refused=0 noops=0 changed=3' one.log
cmp initial.out one.cold
