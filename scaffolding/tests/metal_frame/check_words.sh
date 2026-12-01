#!/usr/bin/env bash
set -euo pipefail
[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]] || { echo 'Requires arm64 macOS and a Metal device' >&2; exit 2; }
out=$(cd "${1:?Linux Metal object package}" && pwd)
libs=$(cd "${2:?extracted SDK library package}" && pwd)
revision=$(git rev-parse HEAD)
[[ $(cat "$out/revision") == "$revision" && $(cat "$libs/revision") == "$revision" ]] || { echo 'Metal word package revision mismatch' >&2; exit 1; }
for dir in "$out" "$out/words" "$libs"; do (cd "$dir" && shasum -a 256 -c SHA256SUMS); done
recipe=$PWD/scaffolding/tests/metal_frame/words.mk
cd "$out/words"
{ sw_vers; xcodebuild -version; xcrun --sdk macosx --show-sdk-version; system_profiler SPDisplaysDataType; } > device.txt
make -j2 -f "$recipe" libs="$libs" all
for mode in run run-asan; do
    for trial in stock edited restored damaged wrong_package; do
        variant=$trial
        asset=$trial
        args=()
        case $trial in
            damaged) variant=stock; asset=stock; args=(--reject-library);;
            wrong_package) variant=stock; asset=edited; args=(--reject-library);;
        esac
        exe=$out/words/$variant/$mode
        dir=$PWD/results/$mode/$trial
        mkdir -p "$dir/webgpu"
        rm -f "$dir/readback.bin"
        cp "$libs/words/$asset/SHA256SUMS" "$dir/"
        lib=webgpu/mix_word.metallib
        cp "$libs/words/$asset/$lib" "$dir/$lib"
        if [[ $trial == damaged ]]; then dd if="$libs/words/stock/$lib" of="$dir/$lib" bs=1 count=16; fi
        (
            cd "$dir"
            sw_vers
            sysctl hw.model
            shasum -a 256 "$exe" "$lib" SHA256SUMS
            MTL_DEBUG_LAYER=1 /usr/bin/time -l "$exe" ${args[@]+"${args[@]}"}
            case $trial in
                damaged|wrong_package) test ! -e readback.bin;;
                *)
                    cmp readback.bin "$out/words/$variant/expected.bin"
                    for file in readback.bin "$out/words/$variant/input.bin"; do
                        dd if="$file" of="${file##*/}.prefix" bs=1 count=256
                        dd if="$file" of="${file##*/}.suffix" bs=1 skip=292
                    done
                    cmp readback.bin.prefix input.bin.prefix
                    cmp readback.bin.suffix input.bin.suffix
                    shasum -a 256 readback.bin readback.bin.prefix readback.bin.suffix
                    ;;
            esac
        ) 2>&1 | tee "$dir/run.log"
        case $trial in
            damaged)
                grep -Fx 'Metal library SHA-256 mismatch' "$dir/run.log"
                grep -Fx 'Rejected word library before encoding' "$dir/run.log";;
            wrong_package)
                grep -Fx 'Metal package receipt SHA-256 mismatch' "$dir/run.log"
                grep -Fx 'Rejected word library before encoding' "$dir/run.log";;
            *) grep -Fx 'Metal command buffer completed and readback saved' "$dir/run.log";;
        esac
    done
done
