#!/usr/bin/env bash
set -euo pipefail
guest=search_guest
corpus=words
source "$(dirname "$0")/record_guest.sh"
test "$(stat -c %s 0000.cold)" = 24
unset SLICE_SEARCH
rc=0
./session 0000.bin first.out 0003.bin 0003.cold > fixed.log || rc=$?
test "$rc" = 1
grep 'refused=1' fixed.log
export SLICE_SEARCH=1 SLICE_GROUPS=1
BATCH_SLICE=1 ./session 0000.bin initial.out "${args[@]}" > replay.log
cmp initial.out 0000.cold
grep '^searches=2$' replay.log
grep '^fixed_reads=1$' replay.log
grep '^proposals=2715 accepted=2528 cancelled=187 refused=0 ' replay.log
SLICE_INSPECT="$d/search.html" ./session 0000.bin first.out 0003.bin 0003.cold > inspector.log
grep -Fq 'Upper bound in retained table' search.html
grep -Fq 'Indexed read from retained table' search.html
