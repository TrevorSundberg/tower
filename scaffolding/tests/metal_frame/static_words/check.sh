#!/usr/bin/env bash
# Linux stock/edit/restore in one private build directory, including the final link.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../../.." && pwd)
example="$root/scaffolding/examples/shader_compute"
archive=$(realpath "${1:?pass PR 14 evidence.tar.gz}")
out=$(realpath -m "${2:?pass new output directory}")
tc=${TOWERC:-$root/build/linux_x64/towerc}
printf '%s  %s\n' 046bdf8c8b459c76d97052b0d5ec9d6c9a519efbc2f7e0b622c4b4acabfe48ab "$archive" | sha256sum -c -
mkdir "$out"
mkdir -p "$out/control" "$out/build" "$out/source/static_metal"
cd "$out/control"
tar -xzOf "$archive" ./sdk.zip > sdk.zip
unzip -p sdk.zip macos-arm64-metal.tar.gz > sdk.tar.gz
tar -xzOf "$archive" ./named.zip > named.zip
for v in stock edited restored; do
    tar -xzOf sdk.tar.gz "./words/$v/webgpu/mix_word.metallib" > "$v.metallib"
done
cmp stock.metallib restored.metallib
cp "$example/static_metal/"{app,linked_words}.tower "$out/source/static_metal/"
cd "$out/build"
build=(make -f "$here/fixture.mk" "TOWERC=$tc" "CONTROL=$out/control" "APP=$out/source/static_metal/app.tower")
"$tc" "$example/guarded_words.tower" --jobs 1 --library -o oracle.o
for v in stock edited restored; do
    dir=$out/$v
    mkdir "$dir"
    transform="$out/source/transforms.tower"
    if [[ $v == edited ]]; then sed 's/x \* 17/x * 19/' "$example/transforms.tower" > "$transform"
    else cp "$example/transforms.tower" "$transform"; fi
    "${build[@]}" > "$dir/build.log" 2>&1 || { cat "$dir/build.log" >&2; exit 1; }
    "${build[@]}" -q app
    make -f "$example/static_metal/sdk.mk" check-prepared
    "$tc" "$transform" --jobs 1 --library -o transform.o
    "$tc" --jobs 1 --link-executable oracle.o transform.o --sysroot "${SYSROOT:-/}" -o oracle
    ./oracle expected > "$dir/expected.bin"
    ./oracle input > "$dir/input.bin"
    test "$(wc -c < "$dir/expected.bin")" -eq 304
    cmp "$dir/input.bin" "$example/webgpu/input.bin"
    for mode in run run-asan; do
        unzip -p "$out/control/named.zip" "words/results/$mode/$v/readback.bin" > "$dir/named-$mode.bin"
        cmp "$dir/expected.bin" "$dir/named-$mode.bin"
    done
    cp app app.o runtime.o section.o app.map words.metal.manifest words.metal "$dir/"
    llvm-objdump --macho --private-headers app > "$dir/headers.txt"
    llvm-objdump --macho --dylibs-used app > "$dir/libraries.txt"
    llvm-objdump --macho --disassemble --dis-symname _word_library_start app > "$dir/start.txt"
    llvm-objdump --macho --disassemble --dis-symname _word_library_end app > "$dir/end.txt"
    llvm-objcopy --dump-section "__TEXT,__tower_metallib=$dir/span.metallib" app objcopy.out
    read -r addr size offset < <(awk '/sectname __tower_metallib$/ {s=1} s && /segname/ && $2!="__TEXT" {exit 1}
        s && $1=="addr" {addr=$2} s && $1=="size" {len=$2} s && $1=="offset" {print addr,len,$2; exit}' "$dir/headers.txt")
    test "$((size))" -eq 3578
    dd if=app of="$dir/file-range.metallib" bs=1 skip="$offset" count="$((size))" status=none
    # For these small LLD images each section getter relaxes to ADR x0, #offset.
    for edge in start end; do
        read -r pc delta < <(awk '/adr[[:space:]]+x0, #/ {sub(/:$/, "", $1); sub(/^#/, "", $NF); print "0x"$1,$NF}' "$dir/$edge.txt")
        expected=$((addr))
        if [[ $edge == end ]]; then expected=$((addr + size)); fi
        test "$((pc + delta))" -eq "$expected"
    done
    cmp "$dir/file-range.metallib" "$dir/span.metallib"
    cmp "$dir/span.metallib" "$out/control/$v.metallib"
    (cd "$dir" && sha256sum app span.metallib expected.bin words.metal words.metal.manifest)
done
cmp "$out/stock/span.metallib" "$out/restored/span.metallib"
cmp "$out/stock/app" "$out/restored/app"
if cmp -s "$out/stock/app" "$out/edited/app"; then echo 'Edit did not change the application' >&2; exit 1; fi
