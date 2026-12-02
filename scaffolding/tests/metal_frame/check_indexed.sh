#!/usr/bin/env bash
set -euo pipefail
verify_only=false
if [[ ${1:-} == --verify-inputs ]]; then verify_only=true; shift; fi
out=$(cd "${1:?usage: check_indexed.sh Linux-object-package}" && pwd)
root=$out/indexed
tests=$PWD/scaffolding/tests/metal_frame
revision=$(git rev-parse HEAD)
[[ $(cat "$root/revision") == "$revision" && $(cat "$out/revision") == "$revision" ]] || { echo 'Indexed Metal source revision mismatch' >&2; exit 1; }
verify_manifest() (
    cd "$1"; shift
    for member do
        [[ -s $member ]] && awk -v file="$member" '$2 == file {n++} END {exit n != 1}' SHA256SUMS ||
            { echo "Missing required checksummed input $PWD/$member" >&2; exit 1; }
    done
    shasum -a 256 -c SHA256SUMS
)
verify_manifest "$out" revision inputs.sha256 draw.metal {fixture,flat,uniform,runtime}.{o,asan.ll} \
    {indexed,words,window}/SHA256SUMS indexed/{3_23,1_7}/{provider,a/words,b/words}.asan.ll
verify_manifest "$root" revision controls/{a,b}.bin {3_23,1_7}/{provider.o,provider.ll,words.metal,words.spv,words.spv.manifest,indexed_package.tower} \
    {3_23,1_7}/{a,b}/{main.tower,words.tower,words.o,words.ll}
verify_manifest "$out/words" {stock,edited,restored}/{words.o,words.asan.ll,mix_word.metal,input.bin,expected.bin}
verify_manifest "$out/window" revision {indirect,vertex_color,perspective,pixels,runtime}.o {indirect,runtime}.asan.ll \
    {draw,vertex,fragment}.metal three_quarter/{vertex,fragment}.metal
cmp "$out/revision" "$out/window/revision"
shasum -a 256 -c "$out/inputs.sha256"
for packet in a b; do cmp "$root/controls/$packet.bin" "$tests/indexed_controls/$packet.bin"; done
for coord in 3_23 1_7; do
    layout="layout=storage-rw-u32,group${coord%_*},binding${coord#*_},stride4"
    grep -Fx "$layout" "$root/$coord/words.spv.manifest" || { echo "Unexpected indexed layout for $coord" >&2; exit 1; }
done
if "$verify_only"; then echo 'Verified Linux Metal package inputs'; exit 0; fi
[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]] || { echo 'Requires native arm64 macOS and Metal' >&2; exit 2; }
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
        manifest=$(shasum -a 256 indexed.manifest)
        pin=$({ printf %s "${manifest%% *}"; cat words.metallib; } | shasum -a 256)
        printf '#define TOWER_INDEXED_MEMORY_PIN "%s"\n' "${pin%% *}" > indexed_pin.h
    )
    build=(make -C "$src" -j2 -f "$tests/words.mk" 'variants=a b' provider=provider runtime_dir=../..
        "indexed_pin_header=$pkg/indexed_pin.h" "package_receipt=$pkg/SHA256SUMS")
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
          for loader in named memory; do
            run=$(mktemp -d "$root/results/$coord-$packet-$mode-$loader.XXXXXX")
            (
                cd "$run"
                if [[ $loader == named ]]; then
                    cp "$pkg"/{SHA256SUMS,words.metallib} .
                    (unset TOWER_INDEXED_STDIN; MTL_DEBUG_LAYER=1 "$src/$packet/$mode") 2>&1 | tee run.log
                else
                    TOWER_INDEXED_STDIN=1 MTL_DEBUG_LAYER=1 "$src/$packet/$mode" < "$pkg/words.metallib" 2>&1 | tee run.log
                    grep -Fx 'Indexed Metal caller storage overwritten' run.log
                    grep -Fx 'Indexed Metal memory digest mismatch' run.log
                fi
                grep -Fx 'Metal command buffer completed and readback saved' run.log
                grep -Fx 'Reflected Metal read/write buffer index' run.log
                ref=$root/controls/$packet.bin
                [[ $(wc -c < readback.bin) -eq 28 ]]
                cmp "$ref" readback.bin
                # Word 3 and the three unbound guard words survive the dispatch.
                dd if=readback.bin of=guards.bin bs=4 skip=3
                dd if="$ref" bs=4 skip=3 | cmp - guards.bin
                shasum -a 256 readback.bin guards.bin
                od -An -v -tx4 readback.bin | tee words.hex
            )
          done
        done
        run=$(mktemp -d "$root/results/$coord-rejections-$mode.XXXXXX")
        (
            cd "$run"
            alternate=1_7
            if [[ $coord == 1_7 ]]; then alternate=3_23; fi
            cp "$root/libraries/$alternate"/{SHA256SUMS,words.metallib} .
            exe=$src/a/$mode
            if TOWER_INDEXED_STDIN=1 MTL_DEBUG_LAYER=1 "$exe" < words.metallib > swapped-memory.log 2>&1; then
                echo 'Unexpectedly admitted swapped resident metallib' >&2; exit 1
            fi
            grep -Fx 'Indexed Metal memory digest mismatch' swapped-memory.log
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
