#!/usr/bin/env bash
# Replay the imported application against the extracted PR 122 framing/final directory.
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
sources=$(cd "$d/../../.." && pwd)
ref=$(realpath -e "${1:?usage: check_linked.sh PR122_REFERENCE NEW_DIRECTORY}")
out=$(realpath -m "${2:?missing new directory}")
: "${TC:?set TC to the Linux compiler}" "${SDK:?set SDK to SPIRV-Tools}"
(cd "$ref" && sha256sum -c <<'SUMS'
250cdd7a878cecb9eca65225288eac8eec503e087ba5e24de5c4240d661915c1  input.bin
555892fc97457b6bededa2e616460ae6b0c951a6ae6ddede86992b11d9c24b7a  expected.bin
232235775a39a5c0641d07704f7f4e385b46c05762130b17d437b8223d1366aa  edited.expected
SUMS
)
mkdir "$out"
mkdir "$out/src" "$out/build"
cp "$d"/*.tower "$d/Makefile" "$out/src/"
check_make() {
    make -C "$out/build" -f "$out/src/Makefile" sources="$sources" TOWERC="$TC" \
        CC="${CC:-clang}" "$@"
}
check_run() {
    local variant=$1 reference=$2
    local target="$out/$variant" oracle=expected.bin
    if [[ $reference == edited ]]; then oracle=edited.expected; fi
    mkdir "$target"
    check_make
    check_make -q
    cp "$out/build/"{allocation,allocation.wasm,allocation.o.d,allocation.wasm.d,allocation.d} "$target/"
    objcopy --dump-section ".tower.spirv=$target/image.spv" "$target/allocation" /dev/null
    cmp "$ref/$reference.spv" "$target/image.spv"
    "$SDK/bin/spirv-val" --target-env vulkan1.1 "$target/image.spv"
    "$SDK/bin/spirv-dis" "$target/image.spv" -o "$target/image.spvasm"
    "$target/allocation" "$ref/input.bin" "$target/native" | tee "$target/native.log"
    cmp "$target/native" "$ref/$reference.vulkan"
    cmp "$target/native" "$ref/$oracle"
    node "$d/webgpu.mjs" "$target/allocation.wasm" "$ref/input.bin" "$ref/$reference.webgpu" "$target/web" | tee "$target/browser.log"
    cmp "$target/web.wgsl" "$ref/$reference.wgsl"
    cmp "$target/native" "$target/web"
}
reject() {
    local diagnostic=$1
    for product in allocation allocation.wasm; do
        if check_make "$product" >"$out/$diagnostic-$product.log" 2>&1; then echo "accepted $diagnostic" >&2; exit 1; fi
        grep -F "$diagnostic" "$out/$diagnostic-$product.log"
        cmp "$out/build/$product" "$out/edited/$product"
    done
    for dep in allocation.o.d allocation.wasm.d allocation.d; do cmp "$out/build/$dep" "$out/edited/$dep"; done
}
check_run ordinary ordinary
sed -i 's/storage_binding: 1, storage_offset: 0/storage_binding: 951, storage_offset: 126626256/' "$out/src/allocate.tower"
check_run compact compact
sed 's/\* 30.0/* 29.0/' "$d/allocate.tower" >"$out/src/allocate.tower"
check_run edited edited
"$TC" "$out/src/cases.tower" --library --target x86_64-pc-linux-gnu --jobs 1 --foundation "$sources/foundation.tower" -o "$out/cpu.o"
${CC:-clang} -Wl,--gc-sections "$out/cpu.o" "$out/build/runtime.o" -o "$out/cpu"
"$out/cpu" guest <"$ref/input.bin" >"$out/edited/cpu"
cmp "$out/edited/cpu" "$out/edited/native"
sed -i 's/push_bytes: 128/push_bytes: 124/' "$out/src/allocate.tower"
reject 'block size must match'
cp "$d/allocate.tower" "$out/src/allocate.tower"
sed -i 's/allocation_bytes(size: usize\*)/allocation_bytes(size: u32*)/' "$out/src/linked.tower"
# A native source call with usize* also fails ordinary argument checking.
for product in allocation allocation.wasm; do
    if check_make "$product" >"$out/consumer-$product.log" 2>&1; then echo 'accepted incompatible accessor' >&2; exit 1; fi
    grep -E 'usize\*|u32\*' "$out/consumer-$product.log"
    cmp "$out/build/$product" "$out/edited/$product"
done
cp "$d/linked.tower" "$out/src/linked.tower"
check_run restored ordinary
for product in allocation allocation.wasm; do cmp "$out/ordinary/$product" "$out/restored/$product"; done
