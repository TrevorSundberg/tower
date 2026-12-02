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
{ sw_vers; sysctl hw.model hw.ncpu; xcodebuild -version; xcrun --sdk macosx --show-sdk-version; system_profiler SPDisplaysDataType; } > device.txt
make -j2 -f "$recipe" libs="$libs" all

# Corrupt only fixture copies. Keep the real MTLB header and total length in
# the malformed case so newLibraryWithData:error: must inspect the contents.
lib=webgpu/mix_word.metallib
stock="$libs/words/stock/$lib"
controls=$(mktemp -d "$out/words/controls.XXXXXX")
trap 'rm -rf "$controls"' EXIT
length=$(wc -c < "$stock")
dd if="$stock" of="$controls/truncated" bs=1 count=$((length - 1))
cp "$stock" "$controls/malformed"
dd if=/dev/zero of="$controls/malformed" bs=1 seek=24 count=$((length - 24)) conv=notrunc
run_trial() (
    mode=$1 trial=$2 variant=$3 loader=$4
    asset=$variant
    args=()
    unset TOWER_WORD_METALLIB
    reason=''
    case $trial in
        damaged) reason='Metal library SHA-256 mismatch';;
        wrong_package) asset=edited; reason='Metal package receipt SHA-256 mismatch';;
        malformed) reason='Device rejected macOS Metal library';;
        wrong_format) reason='Expected an in-memory MTLB library';;
        truncated) reason='In-memory Metal library length mismatch';;
    esac
    exe=$out/words/$variant/$mode
    dir=$out/words/results/$mode/$trial
    mkdir -p "$dir"
    cd "$dir"
    rm -f readback.bin
    if [[ $loader == memory ]]; then
        test ! -e SHA256SUMS && test ! -e webgpu || { echo 'Memory trial has adjacent assets' >&2; exit 1; }
        export TOWER_WORD_METALLIB="$libs/words/$asset/$lib"
        case $trial in
            malformed|truncated) TOWER_WORD_METALLIB="$controls/$trial";;
            wrong_format) TOWER_WORD_METALLIB="$out/words/stock/mix_word.spv";;
        esac
        shasum -a 256 "$TOWER_WORD_METALLIB" "$exe" > inputs.sha256
        if [[ -n $reason ]]; then args=(--reject-memory); fi
    else
        mkdir -p webgpu
        cp "$libs/words/$asset/SHA256SUMS" .
        cp "$libs/words/$asset/$lib" "$lib"
        if [[ $trial == damaged ]]; then dd if="$stock" of="$lib" bs=1 count=16; fi
        shasum -a 256 "$lib" SHA256SUMS "$exe" > inputs.sha256
        if [[ -n $reason ]]; then args=(--reject-library); fi
    fi
    MTL_DEBUG_LAYER="${5:-1}" /usr/bin/time -l "$exe" ${args[@]+"${args[@]}"} 2>&1 | tee run.log
    if [[ -n $reason ]]; then
        grep -Fx "$reason" run.log
        grep -Fx 'Rejected word library before encoding' run.log
        test ! -e readback.bin
        return
    fi
    grep -Fx 'Metal command buffer completed and readback saved' run.log
    cmp readback.bin "$out/words/$variant/expected.bin"
    for file in readback.bin "$out/words/$variant/input.bin"; do
        dd if="$file" of="${file##*/}.prefix" bs=1 count=256
        dd if="$file" of="${file##*/}.suffix" bs=1 skip=292
    done
    cmp readback.bin.prefix input.bin.prefix
    cmp readback.bin.suffix input.bin.suffix
    shasum -a 256 readback.bin readback.bin.prefix readback.bin.suffix > packet.sha256
)
for mode in run run-asan; do
    for variant in stock edited restored; do
        run_trial "$mode" "$variant" "$variant" named
        run_trial "$mode" "memory-$variant" "$variant" memory
    done
    for trial in damaged wrong_package; do run_trial "$mode" "$trial" stock named; done
    for trial in malformed wrong_format truncated; do run_trial "$mode" "$trial" stock memory; done
done

# Serialize the paired host-side loads, alternating first position. Every
# sample repeats the full packet check before it enters the comparison.
summary="$controls/load-cost.tsv"
printf 'pair\tloader\tregistry_id\tmach_ticks\n' > "$summary"
device=''
for pair in 1 2 3 4; do
    order=(named memory)
    if (( pair % 2 == 0 )); then order=(memory named); fi
    for loader in "${order[@]}"; do
        trial="cost-$pair-$loader"
        run_trial run "$trial" stock "$loader" 0
        log="results/run/$trial/run.log"
        registry=$(awk '/^Metal registryID$/ {getline; print}' "$log")
        ticks=$(awk '/^Metal shader load ticks$/ {getline; print}' "$log")
        [[ $registry =~ ^[0-9]+$ && $ticks =~ ^[0-9]+$ ]] || { echo "Invalid sample in $log" >&2; exit 1; }
        device=${device:-$registry}
        [[ $registry == "$device" ]] || { echo "Selected device changed in $log" >&2; exit 1; }
        printf '%s\t%s\t%s\t%s\n' "$pair" "$loader" "$registry" "$ticks" >> "$summary"
    done
done
cp "$summary" results/load-cost.tsv
