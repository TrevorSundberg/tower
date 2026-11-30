#!/usr/bin/env bash
set -euo pipefail
d=$PWD/build/probe
mkdir -p "$d/negative"
cp -r scaffolding "$d/negative/"
src=$d/negative/scaffolding
sed -i 's/var tag = state.frame + 1;/var tag = state.frame + 1;/; /\/\/ Stamp the unused/{n;s/var tag = state.frame + 1;/var tag = state.frame < 8 ? state.frame + 1 : state.frame;/;}' "$src/examples/vulkan_generated_draw/window_draw.tower"
bash "$d/build.sh" "$src" bad_tag >"$d/evidence/build-bad-tag.log" 2>&1
for mode in staging-split-quiet-tag trace-split-fence; do
    status=0
    "$d/run-local" bad_tag "$mode" "stale-$mode" || status=$?
    test "$status" = 1
    report="$d/evidence/stale-$mode"
    diff -u <(seq 1 8; seq 8 11) <(sed -n 's/^gpu_frame_tag=//p' "$report/stdout")
    cmp "$d/evidence/base-warm/sha256" "$report/sha256"
    grep -Fx 'staging frame tag mismatch' "$report/stdout"
    diff -u <(seq 0 11) <(sed -n 's/^checked_frame=//p' "$report/stdout")
done
