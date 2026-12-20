#!/usr/bin/env bash
set -euo pipefail
guest=array_guest
slot=1
if [[ ${4:-} == wide ]]; then guest=wide_array_guest; slot=5; fi
corpus=words
source "$(dirname "$0")/record_guest.sh"
test "$(stat -c %s 0000.cold)" = 12
unset SLICE_ARRAY_READS
rc=0
./session 0000.bin first.out 0003.bin 0003.cold > fixed.log || rc=$?
test "$rc" = 1
grep 'refused=1' fixed.log
export SLICE_ARRAY_READS=1 SLICE_GROUPS=1
BATCH_SLICE=1 ./session 0000.bin initial.out "${args[@]}" > replay.log
cmp initial.out 0000.cold
grep '^array_reads=3$' replay.log
grep '^proposals=2715 accepted=2528 cancelled=187 refused=0 ' replay.log
SLICE_INSPECT="$d/array.html" ./session 0000.bin first.out 0003.bin 0003.cold > inspector.log
grep -Fq 'Array read from recorded stores' array.html
grep -Fq "Read element $slot from" array.html
