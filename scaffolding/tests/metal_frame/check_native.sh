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
    if [[ $mode == asan ]]; then suffix=.asan; san=(-fsanitize=address,undefined -fno-sanitize-recover=all); fi
    xcrun clang "${flags[@]}" ${san[@]+"${san[@]}"} "$metal/frame_abi.m" "$testdir/sdk_reference.m" \
        "$out/fixture$suffix.o" "$out/runtime$suffix.o" -Wl,-dependency_info,"$out/link-$mode.inputs" \
        -framework Foundation -framework Metal -framework CoreGraphics -lobjc -o "$out/check-$mode"
    (cd "$testdir" && MTL_DEBUG_LAYER=1 "$out/check-$mode") 2>&1 | tee "$out/$mode.log"
done
# Record CPU encoding time only after both release and checked executions pass.
(cd "$testdir" && MTL_DEBUG_LAYER=0 /usr/bin/time -l "$out/check-release" --measure) 2>&1 | tee "$out/encoding.log"
