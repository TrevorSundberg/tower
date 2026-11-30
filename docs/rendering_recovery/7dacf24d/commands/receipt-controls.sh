#!/usr/bin/env bash
set -euo pipefail
source build/probe/env
export d
cd "$d"
mkdir -p evidence/receipt-controls bad-route/scaffolding/examples/macos_window bad-route/report
# Apply the production checker to single-defect copies of the same passing stdout.
for defect in shared replaced missing-wait; do
    dir="$d/evidence/receipt-controls/$defect"; mkdir "$dir"
    case "$defect" in
        shared) source_file=warm-trace-shared-fence; sed_cmd=cat ;;
        replaced) source_file=warm-trace-split-fence ;;
        missing-wait) source_file=warm-trace-split-fence ;;
    esac
    log="$d/evidence/$source_file/stdout"
    case "$defect" in
        shared) cp "$log" "$dir/app.stdout" ;;
        replaced) awk '/^fence_frame=6$/ {change=1} change && /^submit_fence=/ {$0="submit_fence=0000000000000001"} {print}' "$log" >"$dir/app.stdout" ;;
        missing-wait) sed '1,/^submit_wait_result=0$/ {/^submit_wait_result=0$/d;}' "$log" >"$dir/app.stdout" ;;
    esac
    status=0
    (cd "$dir" && mode=--trace-split-fence bash -eu "$d/route/receipts.sh") >"$dir/receipt.log" 2>&1 || status=$?
    echo "$status" >"$dir/exit"; test "$status" = 1
done
sed 's|"$d/native/candidate"|"$app"|' "$d/route/scaffolding/examples/macos_window/check_native.sh" | sed '/^status=0/a app=$d/native/candidate; if [[ $dir == report/2-staging-split-quiet-tag ]]; then app=$d/native/bad_tag; fi' >"$d/bad-route/scaffolding/examples/macos_window/check_native.sh"
chmod +x "$d/bad-route/scaffolding/examples/macos_window/check_native.sh"
cd "$d/bad-route"
status=0
ARCH=x86_64 ADAPTER=0 bash -eo pipefail ../route/launch.sh >"$d/evidence/bad-route.log" 2>&1 || status=$?
echo "$status" >"$d/evidence/bad-route.exit"
test "$status" = 1
test "$(cat report/2-staging-split-quiet-tag.exit)" = 1
test "$(cat report/13-generated-draw.exit)" = 0
mv report "$d/evidence/bad-route"
