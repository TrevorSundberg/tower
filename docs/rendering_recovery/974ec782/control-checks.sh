#!/usr/bin/env bash
set -euxo pipefail
. build/linux-env
cd "$l"
# Use disposable copies for corruption tests. SDL locates these by executable.
mkdir -p negative output
cp -a resources/. negative/
cd output
reject() {
    label=$1 expected=$2; shift 2
    if timeout 45 "$@" >"$e/$label.log" 2>&1; then echo "unexpected success $label"; return 1; else code=$?; fi
    echo "$label exit=$code"
    test "$code" = "$expected"
}
timeout 45 ../resources/window --frames 3 >"$e/linux-default.log" 2>&1
grep -Fx presented_frames=3 "$e/linux-default.log"
timeout 45 ../resources/window --push-colors 2643169 5941784 --frames 3 >"$e/linux-push.log" 2>&1
grep -Fx presented_frames=3 "$e/linux-push.log"
reject invalid-options 2 ../negative/window --generated-draw --frames 3
cp ../negative/triangle.spv ../negative/generated_draw/triangle.spv
reject fullscreen-vertex 1 ../negative/window --generated-draw
cp ../resources/generated_draw/triangle.spv ../negative/generated_draw/
printf '\0' | dd of=../negative/generated_draw/three.bin bs=1 seek=271 conv=notrunc status=none
# Suffix byte is expected to be 0x5a.
printf '\0' | dd of=../negative/generated_draw/three.bin bs=1 seek=283 conv=notrunc status=none
reject packet-guard 1 ../negative/window --generated-draw
grep -Fx packet_mismatch_frame=1 "$e/packet-guard.log"
cp ../resources/generated_draw/three.bin ../negative/generated_draw/
printf '\0' | dd of=../negative/generated_draw/small-triangle.rgba bs=1 seek=3 conv=notrunc status=none
reject pixel-ref 1 ../negative/window --generated-draw
grep -Fx pixel_mismatch_frame=7 "$e/pixel-ref.log"
