#!/usr/bin/env bash
set -euo pipefail
source build/qualification/env
export d
for name in generated-draw generated-draw-shared-fence; do
    for defect in gpu_frame_tag submit_wait_result; do
        dir="$d/evidence/reject-$name-$defect"
        mkdir "$dir"
        ( cd "$dir"
          cp "$d/evidence/warm-split/stdout" app.stdout
          echo "$defect=1" >>app.stdout
          status=0
          mode=--$name bash -eu "$d/route/receipts.sh" >receipt.log 2>&1 || status=$?
          echo "$status" >exit
          test "$status" = 1 )
    done
done
# Replay a single changed prefix guard and a single changed final pixel
# through the ordinary native stream checker.
cd "$d/native/generated_draw"
for defect in guard pixel; do
    dir="$d/evidence/reject-$defect"; mkdir "$dir"
    gzip -dc "$d/evidence/warm-split/frames.bin.gz" >"$dir/frames.bin"
    if [[ $defect == guard ]]; then
        printf '\000' | dd of="$dir/frames.bin" bs=1 seek=16 conv=notrunc status=none
    else
        printf '\000' | dd of="$dir/frames.bin" bs=1 seek=$(($(stat -c %s "$dir/frames.bin")-1)) conv=notrunc status=none
    fi
    status=0
    "$d/native/check" "$dir/frames.bin" >"$dir/stdout" || status=$?
    echo "$status" >"$dir/exit"
    gzip -1 "$dir/frames.bin"
    test "$status" = 1
    test "$(grep -c '^checked_frame=' "$dir/stdout")" = 11
done
