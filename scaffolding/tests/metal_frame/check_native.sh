#!/usr/bin/env bash
# From the same revision on the Mac, with the Linux package's output directory.
set -euo pipefail
[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]] || { echo 'Requires native arm64 macOS' >&2; exit 2; }
out=$(cd "${1:?usage: check_native.sh package-directory}" && pwd)
[[ $(git rev-parse HEAD) == "$(cat "$out/revision")" ]]
(cd "$out" && shasum -a 256 -c SHA256SUMS)
shasum -a 256 -c "$out/inputs.sha256"
testdir="$PWD/scaffolding/tests/metal_frame"
metal="$PWD/scaffolding/library/graphics/metal"
shader="$PWD/scaffolding/examples/native_metal/draw.metal"
{
    sw_vers
    sysctl hw.model hw.ncpu
    xcrun clang --version
    xcrun --sdk macosx --show-sdk-version
    system_profiler SPDisplaysDataType
} > "$out/device.txt"
cat "$out/device.txt"
# Some hosted guests restrict the kernel extension inventory. Preserve its
# diagnostic and still exercise MTLCreateSystemDefaultDevice in the fixture.
if ! kmutil showloaded > "$out/loaded-drivers.txt" 2>&1; then
    echo 'Kernel driver inventory unavailable; see loaded-drivers.txt' >&2
fi
flags=(-arch arm64 -mmacosx-version-min=11.0 -O2 -Wall -Wextra -Werror -fno-objc-arc)
xcrun clang "${flags[@]}" -S "$testdir/sdk_reference.m" -o "$out/sdk-reference.s"
xcrun clang "${flags[@]}" -S "$metal/frame_abi.m" -o "$out/aggregate-abi.s"
for mode in release asan; do
    suffix='' san=()
    if [[ $mode == asan ]]; then
        suffix=.asan
        san=(-fsanitize=address,undefined -fno-sanitize-recover=all)
        for module in fixture flat uniform runtime; do
            xcrun clang -target arm64-apple-macos11 -O1 -fsanitize=address -c "$out/$module.asan.ll" \
                -o "$out/$module.asan.o" 2>&1 | tee "$out/$module-instrument.log"
            xcrun nm -u "$out/$module.asan.o" > "$out/$module-asan-imports.txt"
            grep -Eq '__asan(_abi)?_(report_|load|store)' "$out/$module-asan-imports.txt"
        done
    fi
    xcrun clang "${flags[@]}" ${san[@]+"${san[@]}"} "$metal/frame_abi.m" "$testdir/sdk_reference.m" \
        "$out/fixture$suffix.o" "$out/runtime$suffix.o" -Wl,-dependency_info,"$out/link-$mode.inputs" \
        -framework Foundation -framework Metal -framework CoreGraphics -lobjc -o "$out/check-$mode" 2>&1 | tee "$out/link-$mode.log"
    (cd "$testdir" && MTL_DEBUG_LAYER=1 "$out/check-$mode") 2>&1 | tee "$out/$mode.log"
    for scene in flat uniform; do
        run="$out/$scene-$mode"
        mkdir -p "$run"
        rm -f "$run/surface.rgba" "$run/arguments.bin"
        cp "$shader" "$run/draw.metal"
        xcrun clang "${flags[@]}" ${san[@]+"${san[@]}"} -DTOWER_METAL_INDIRECT_APP \
            "$metal/frame_abi.m" "$testdir/sdk_reference.m" "$out/$scene$suffix.o" "$out/runtime$suffix.o" \
            -Wl,-dependency_info,"$out/$scene-$mode.inputs" -framework Foundation -framework Metal \
            -framework CoreGraphics -lobjc -o "$run/check"
        (cd "$run" && MTL_DEBUG_LAYER=1 ./check) 2>&1 | tee "$out/$scene-$mode.log"
        grep -A1 -x 'Metal vertex count' "$out/$scene-$mode.log" | grep -qx '3'
        surface=e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d
        if [[ $scene == uniform ]]; then surface=2006e2dde3b82170c733d17bd4f8e72dbe634cebc7e175b675a070b706b9dfb3; fi
        (cd "$run" && printf '%s  %s\n' "$surface" surface.rgba \
            4517dfe9dea6c8ad7ff2cf883dbdcadbcedf77b7c2e16e3552d7447f872f5584 arguments.bin | shasum -a 256 -c - \
            && shasum -a 256 surface.rgba arguments.bin) | tee -a "$out/$scene-$mode.log"
    done
done
# Record CPU encoding time only after both release and checked executions pass.
(cd "$testdir" && MTL_DEBUG_LAYER=0 /usr/bin/time -l "$out/check-release" --measure) 2>&1 | tee "$out/encoding.log"
