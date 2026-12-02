#!/usr/bin/env bash
set -euo pipefail
[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]] || { echo 'Requires native arm64 macOS and Metal' >&2; exit 2; }
out=$(cd "${1:?usage: check_indexed.sh Linux-object-package}" && pwd)
root=$out/indexed
tests=$PWD/scaffolding/tests/metal_frame
revision=$(git rev-parse HEAD)
[[ $(cat "$root/revision") == "$revision" && $(cat "$out/revision") == "$revision" ]] || { echo 'Indexed Metal source revision mismatch' >&2; exit 1; }
for dir in "$out" "$root"; do (cd "$dir" && shasum -a 256 -c SHA256SUMS); done
mkdir -p "$root/results"
{ sw_vers; sysctl hw.model; xcodebuild -version; xcrun --sdk macosx --show-sdk-version; system_profiler SPDisplaysDataType; } > "$root/results/device.txt"
cp "$root/revision" "$root/results/"
for coord in 3_23 1_7; do
    pkg=$root/libraries/$coord
    src=$root/$coord
    mkdir -p "$pkg"
    cp "$src"/{words.metal,indexed_package.tower} "$pkg/"
    cp "$src/words.spv.manifest" "$pkg/indexed.manifest"
    (
        cd "$pkg"
        xcrun --sdk macosx metal -mmacosx-version-min=11.0 -std=macos-metal2.2 -c words.metal -o words.air
        xcrun --sdk macosx metallib words.air -o words.metallib
        shasum -a 256 words.metallib words.metal indexed.manifest indexed_package.tower > SHA256SUMS
    )
    build=(make -C "$src" -j2 -f "$tests/words.mk" 'variants=a b' provider=provider runtime_dir=../.. "package_receipt=$pkg/SHA256SUMS")
    "${build[@]}" all
    if [[ $coord == 3_23 ]]; then
        # Each link input independently invalidates the executable exactly once.
        objects=(a/words.o a/entry.o abi.o provider.o)
        for input in "${objects[@]}" ../../runtime.o; do
            # The macOS system make can compare mtimes at whole-second resolution.
            sleep 1
            touch "$src/$input"
            "${build[@]}" -q "${objects[@]}"
            status=0
            "${build[@]}" -q a/run || status=$?
            [[ $status == 1 ]] || { echo "Expected a pending link after touching $input, got $status" >&2; exit 1; }
            "${build[@]}" a/run
            "${build[@]}" -q a/run
        done
    fi
done
for mode in run run-asan; do
    for coord in 3_23 1_7; do
        src=$root/$coord
        pkg=$root/libraries/$coord
        for packet in a b; do
            run=$(mktemp -d "$root/results/$coord-$packet-$mode.XXXXXX")
            (
                cd "$run"
                cp "$pkg"/{SHA256SUMS,words.metallib} .
                MTL_DEBUG_LAYER=1 "$src/$packet/$mode" 2>&1 | tee run.log
                grep -Fx 'Metal command buffer completed and readback saved' run.log
                grep -Fx 'Reflected Metal read/write buffer index' run.log
                ref=$tests/indexed_controls/$packet.bin
                [[ $(wc -c < readback.bin) -eq 28 ]]
                cmp "$ref" readback.bin
                # Word 3 and the three unbound guard words survive the dispatch.
                dd if=readback.bin of=guards.bin bs=4 skip=3
                dd if="$ref" bs=4 skip=3 | cmp - guards.bin
                shasum -a 256 readback.bin guards.bin
            )
        done
        run=$(mktemp -d "$root/results/$coord-rejections-$mode.XXXXXX")
        (
            cd "$run"
            alternate=1_7
            if [[ $coord == 1_7 ]]; then alternate=3_23; fi
            cp "$root/libraries/$alternate"/{SHA256SUMS,words.metallib} .
            exe=$src/a/$mode
            MTL_DEBUG_LAYER=1 "$exe" --reject-package > wrong-package.log 2>&1
            grep -Fx 'Metal package receipt SHA-256 mismatch' wrong-package.log
            cp "$pkg"/{SHA256SUMS,words.metallib} .
            MTL_DEBUG_LAYER=1 "$exe" --reject-layout > wrong-layout.log 2>&1
            grep -Fx 'Indexed Metal layout manifest mismatch' wrong-layout.log
            for probe in wrong-group wrong-binding short-range oversize wrong-access; do
                case $probe in
                    wrong-group|wrong-binding) diagnostic='Indexed Metal logical binding mismatch';;
                    short-range) diagnostic='Invalid indexed Metal word range';;
                    oversize) diagnostic='Invalid Metal compute buffer range';;
                    wrong-access) diagnostic='Indexed Metal binding requires a storage buffer from this batch';;
                esac
                if MTL_DEBUG_LAYER=1 "$exe" "--$probe" > "$probe.log" 2>&1; then
                    echo "Unexpected success for $probe" >&2; exit 1
                fi
                grep -Fx "$diagnostic" "$probe.log"
            done
            test ! -e readback.bin
        )
    done
done
