#!/usr/bin/env bash
set -euo pipefail
guest=window_guest
corpus=window
source "$(dirname "$0")/record_guest.sh"
test "$(stat -c %s 0000.cold)" = 16384
export SLICE_GROUPS=1
BATCH_SLICE=1 ./session 0000.bin baseline.out "${args[@]}" > baseline.log
cmp baseline.out 0000.cold
export SLICE_BATCH_WRITES=1
BATCH_SLICE=1 ./session 0000.bin initial.out "${args[@]}" > replay.log
cmp initial.out 0000.cold
grep -F 'proposals=2715 accepted=2528 cancelled=187 refused=0' replay.log
head -4 replay.log
tail -3 replay.log
for log in baseline.log replay.log; do
    grep -F 'proposals=2715 accepted=2528 cancelled=187 refused=0 noops=188 changed=2527' "$log" > "$log.summary"
    grep '^ops=' "$log" | cut -d' ' -f1,3 >> "$log.summary"
done
cmp baseline.log.summary replay.log.summary
SLICE_INSPECT="$d/window.html" ./session 0000.bin initial.out 0005.bin 0005.cold > inspector.log
grep -qF 'Output byte' window.html

# Isolate each offset and its undo. The byte leaves the low word after
# eight shifts. The previous lanes and saved XOR extend the output by
# two records. Near EOF the suffix is shorter. No edit may replay more
# work than the first full window, even across an allocation boundary.
single=()
for file in {0001..0512}.bin; do
    single+=("$file" "${file%.bin}.cold" 0000.bin 0000.cold)
done
./session 0000.bin single.out "${single[@]}" > single.log
cmp single.out 0000.cold
grep '^ready=' single.log > single.results
test "$(wc -l < single.results)" = 1024
test "$(head -1006 single.results | grep -c '^ready=1 same=1 ops=75 blocks=2[56] bytes=48 ')" = 1006
test "$(tail -2 single.results | grep -c '^ready=1 same=1 ops=6 blocks=3 bytes=2 ')" = 2
grep -q 'Repeated instructions' window.html
grep -q 'Shift</b>.*<td>Converged' window.html
grep -q 'Output byte</b>.*Offset 128<' window.html
grep -q 'Output byte</b>.*Offset 447<' window.html
grep -qE '8 of 511<td><a href=#r[0-9]+>5</a><td>12<td><a href=#r[0-9]+>' window.html
grep -qE '1 of 512<td><a href=#r[0-9]+>5</a><td>5' window.html
