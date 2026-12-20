#!/usr/bin/env bash
set -euo pipefail
guest=window_guest
corpus=schedules
source "$(dirname "$0")/record_guest.sh"
export SLICE_GROUPS=1 SLICE_BATCH_WRITES=1 SLICE_SPLICE=1 BATCH_SLICE=1
export SLICE_TRAIN=1 SLICE_ONLINE=1 SLICE_PATHS=8 SLICE_FILTER=1
export SLICE_LEARN_DIR="$d/captures"
mkdir "$SLICE_LEARN_DIR"
./session "${args[@]}" > schedules.log
grep -E '^(accepted|splices|recordings|checks)=' schedules.log
# Only the first seven committed changes require another recording.
# A rejected cancellation must leave the preceding slot unchanged.
grep -q '^recordings=7 .* histories=8 unresolved=0 cancelled_misses=1$' schedules.log
grep -q '^splices=2711 .* revision=2526$' schedules.log
test "$(grep -c '^recorded=[1-7] sample=[1-7] visible=0 ' schedules.log)" = 7
grep '^path=' schedules.log > decisions
test "$(head -21 decisions | grep -c ' writes=0 visible=0 ')" = 13
test "$(tail -n +22 decisions | grep -c '^path=[0-7] ')" = 2690
for i in {0..7}; do cmp "captures/capture-0$i" 0000.cold; done
"$p/retention" schedules.log

# Recheck every filtered-out history. The extra declined attempts add
# dispatches but cannot affect which history publishes or its writes.
mkdir audited
SLICE_FILTER_AUDIT=1 SLICE_LEARN_DIR="$d/audited" ./session "${args[@]}" > audited.log
diff -qr captures audited
for log in schedules.log audited.log; do
    grep -E '^(path|recorded)=' "$log" | sed -E 's/ ops=[0-9]+//;s/ ns=.*//' > "$log.decisions"
done
cmp schedules.log.decisions audited.log.decisions
grep -q '^recordings=7 .* histories=8 unresolved=0 cancelled_misses=1$' audited.log
