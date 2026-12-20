#!/usr/bin/env bash
# Generate the complete stream before recording. Every edit has its own
# independent ordinary compiler result, including edits that miss all paths.
set -euo pipefail
p=$(realpath "${1:?private build}")
tc=$(realpath "${2:?ordinary towerc}")
out=$(realpath -ms "${3:?new output directory}")
mkdir "$out" "$out/src" "$out/paths"
export tc LC_ALL=C
"$p/generate" "$out/src" operand resize
find "$out/src" -name '*.tower' -print0 | xargs -0 -P "${TOWER_BUILD_JOBS:-4}" -n 1 bash -c '
    set -eu
    f=$1
    /usr/bin/time -f "%e %U %M" -o "${f%.tower}.time" "$tc" "$f" --jobs 1 --emit foundation -o "${f%.tower}.cold"
' --
export SLICE_RECENT_LENGTH=1 SLICE_SPLICE=1
export SLICE_PAGE_FILTER=1 SLICE_EARLY_EXIT=1 SLICE_SKIP_PREFIX=1
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_RESTART=1 SLICE_PROBES=1 SLICE_PREFIXES=1
export SLICE_GROUPS=1 SLICE_BATCH_WRITES=1 SLICE_AUDIT=1 SLICE_COVERAGE=1 BATCH_SLICE=1
export SLICE_ONLINE=1 SLICE_TRAIN=1 SLICE_FILTER=1 SLICE_PATHS=64
export SLICE_LEARN_DIR="$out/paths"
unset SLICE_LIVE_ARMS SLICE_EMIT SLICE_REBIND SLICE_SCALAR SLICE_RECYCLE
cases=("$out/src/"{0001..1023}.{tower,cold})
"$p/session" "$out/src/"0000.{tower,cold} "${cases[@]}" "${cases[@]}" > "$out/run.log"
grep '^path=' "$out/run.log" > "$out/results"
test "$(wc -l < "$out/results")" = 2710
# 1023 warm proposals plus 93 cancellations, 93 repeats and 146 undos.
tail -1355 "$out/results" > "$out/warm"
test "$(grep -c '^path=[0-9]' "$out/warm")" = 1355
test "$(grep -c ' cancel=1 ' "$out/warm")" = 93
test "$(grep -c ' cancel=0 ops=0 writes=0 visible=0 ' "$out/warm")" -ge 93
# Even a switch to an older history should skip the common ends.
# The full scan of inactive slots examined over 300000 positions.
grep -E "^splices=2710 .* examined=[1-9][0-9]{0,4} " "$out/run.log" > /dev/null
grep -E "^skipped_inputs=[1-9][0-9]+ controller_bytes=" "$out/run.log"
grep -E "^splices=2710 inserted=[1-9][0-9]* removed=[1-9][0-9]* examined=[1-9][0-9]* revision=2525$" "$out/run.log"
grep -E '^recordings=[1-9][0-9]* .* unresolved=0 ' "$out/run.log"
grep -E '^(accepted|checks)=' "$out/run.log"
"$p/retention" "$out/run.log"
