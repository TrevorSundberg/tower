#!/usr/bin/env bash
set -euo pipefail
guest=aggregate_guest
corpus=words
source "$(dirname "$0")/record_guest.sh"
test "$(stat -c %s 0000.cold)" = 288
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
SLICE_INSPECT="$d/aggregate.html" ./session 0000.bin initial.out 0005.bin 0005.cold > inspector.log
grep -qF 'Output byte' aggregate.html
grep -qF 'bytes [0, 8)' aggregate.html
