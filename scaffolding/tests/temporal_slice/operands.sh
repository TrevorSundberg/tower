#!/usr/bin/env bash
# Host boundary for source generation, fresh compiler invocations and timing.
set -euo pipefail
p=$(realpath "${1:?private build}")
tc=$(realpath "${2:?ordinary towerc}")
d=$(realpath -ms "${3:?new comparison directory}")
mkdir "$d"
export tc LC_ALL=C SLICE_AUDIT=1
unset SLICE_LIVE_ARMS BATCH_SLICE SLICE_INDEXED SLICE_SCANS SLICE_COVERAGE SLICE_REQUIRE_VISIT SLICE_SWEEP
"$p/session" --check-memory | tee "$d/memory.log"
for name in print many assign body sum call decimal; do
    mkdir "$d/$name"
    "$p/generate" "$d/$name" operand "$name"
done
find "$d" -name '*.tower' -print0 | xargs -0 -P "${TOWER_BUILD_JOBS:-4}" -n 1 bash -c '
    set -eu
    f=$1
    /usr/bin/time -f "%e %U %M" -o "${f%.tower}.time" "$tc" "$f" --jobs 1 --emit foundation -o "${f%.tower}.cold"
' --

# This particular transition must work. Cancel it, check the unchanged
# parent, commit, repeat, undo, then confirm that the undo was idempotent.
group=$d/call
SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_REQUIRE_VISIT=1 BATCH_SLICE=1 \
    "$p/session" "$group/0001.tower" "$d/check.foundation" "$group"/{0001,0002,0002,0001}.{tower,cold} | tee "$d/check.log"
cmp "$group/0001.cold" "$d/check.foundation"

# The edited entry moves past another occupied visit. The destinations
# are independent. Require cancellation, publication, repeat and undo.
SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_COMMUTE=1 SLICE_PROBES=1 SLICE_RESTART=1 \
    SLICE_SKIP_PREFIX=1 SLICE_EARLY_EXIT=1 SLICE_PREFIXES=1 SLICE_REQUIRE_VISIT=1 BATCH_SLICE=1 \
    "$p/session" "$group/0001.tower" "$d/scatter.foundation" "$group"/{0001,0006,0006,0001}.{tower,cold} > "$d/scatter.log"
cmp "$group/0001.cold" "$d/scatter.foundation"
grep '^proposals=7 accepted=6 cancelled=1 refused=0 noops=4 changed=3$' "$d/scatter.log"

# Coverage mode exits 3 for a complete comparison with both changed,
# verified candidates and guard refusals. Any other failure is fatal.
measure_operand_group() {
    local group=$1 base=$2 destination=$3 file status=0
    local -a args=()
    mkdir "$destination"
    for file in "$group"/*.tower; do args+=("$file" "${file%.tower}.cold"); done
    SLICE_COVERAGE=1 /usr/bin/time -v -o "$destination/session.time" "$p/session" \
        "$group/$base.tower" "$destination/base.foundation" "${args[@]}" > "$destination/session.log" || status=$?
    if [[ $status != 0 && $status != 3 ]]; then tail -8 "$destination/session.log"; return "$status"; fi
    cmp "$group/$base.cold" "$destination/base.foundation"
    printf '%s exit=%s ' "$destination" "$status"
    grep '^proposals=' "$destination/session.log"
}
for name in print many assign body sum call; do
    BATCH_SLICE=1 measure_operand_group "$d/$name" 0000 "$d/fixed-$name"
    BATCH_SLICE=1 SLICE_INDEXED=1 measure_operand_group "$d/$name" 0000 "$d/moves-$name"
done
for name in assign body sum call; do
    for base in {0001..0008}; do
        SLICE_INDEXED=1 measure_operand_group "$d/$name" "$base" "$d/moves-$name-$base"
        SLICE_INDEXED=1 SLICE_SCANS=1 measure_operand_group "$d/$name" "$base" "$d/scans-$name-$base"
    done
done

# These edits include 0 and 1, which exercise additional lexer decisions.
export SLICE_INDEXED=1 SLICE_SCANS=1 SLICE_PROBES=1 SLICE_PREFIXES=1
export SLICE_GROUPS=1 SLICE_BATCH_WRITES=1 SLICE_RESTART=1
for base in {0000..0004}; do
    measure_operand_group "$d/decimal" "$base" "$d/decimal-fixed-$base"
    SLICE_LIVE_ARMS=1 measure_operand_group "$d/decimal" "$base" "$d/decimal-live-$base"
done
