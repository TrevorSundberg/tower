#!/usr/bin/env bash
# Run the three finished applications on the selected Metal device.
set -euo pipefail
[[ $(uname -s)/$(uname -m) == Darwin/arm64 ]] || { echo 'Requires arm64 macOS with Metal' >&2; exit 2; }
cases=$(cd "${1:?directory with stock, edited, restored}" && pwd)
mkdir "${2:?new results directory}"
results=$(cd "$2" && pwd)
{ sw_vers; sysctl hw.model; system_profiler SPDisplaysDataType; } > "$results/device.txt"
unset TOWER_WORD_METALLIB
for v in stock edited restored; do
    dir=$cases/$v
    mkdir -p "$results/$v/bin" "$results/$v/empty"
    cp "$dir/app" "$results/$v/bin/app"
    cd "$results/$v/empty"
    codesign --verify ../bin/app
    shasum -a 256 "$dir/app" "$dir/expected.bin" > "../$v.inputs"
    MTL_DEBUG_LAYER=1 ../bin/app > "../$v.log" 2>&1 || { cat "../$v.log" >&2; exit 1; }
    grep -Fx 'Metal command buffer completed and readback saved' "../$v.log"
    test "$(wc -c < readback.bin)" -eq 304
    cmp readback.bin "$dir/expected.bin"
    dd if=readback.bin of=prefix bs=1 count=256
    dd if="$dir/input.bin" of=input.prefix bs=1 count=256
    dd if=readback.bin of=suffix bs=1 skip=292
    dd if="$dir/input.bin" of=input.suffix bs=1 skip=292
    cmp prefix input.prefix
    cmp suffix input.suffix
    shasum -a 256 readback.bin
done
