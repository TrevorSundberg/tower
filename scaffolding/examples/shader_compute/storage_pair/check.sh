#!/usr/bin/env bash
# Qualify the two storage descriptors against the published Draw body and oracle.
set -euo pipefail
: "${TC:?set TC to the absolute path to towerc}" "${SDK:?set SDK to the SPIRV-Tools prefix}"
d=$(cd "$(dirname "$0")" && pwd)
s=$(realpath "$d/../../..")
# The offline form takes an optional, already annotated and checksummed source.
packages=false
structured=
if [[ ${1:-} == --packages ]]; then
    packages=true
    out=${2:?usage: check.sh --packages NEW_OUTPUT_DIR [STRUCTURED_SOURCE]}
    if [[ -n ${3:-} ]]; then structured=$(realpath "$3"); fi
else
    src=$(realpath "${1:?usage: check.sh DRAW_SOURCE DRAW_ORACLE NEW_OUTPUT_DIR}")
    oracle=$(realpath "${2:?}")
    out=${3:?}
    echo "c612a1c8ff44e8e28b5a0b97a6e908a958e3eb8df83995e22b948a6a98af7f8d  $src" | sha256sum -c
fi
mkdir "$out"
cd "$out"
export LC_ALL=C
opts=(--shader-stage compute --shader-asset words --workgroup-size 1x1x1 --emit shader
      --providers "$(dirname "$TC")/share/tower/library/graphics/providers/catalog.tower")
emit() {
    local ext=$1 source=$2 out=$3 coord=$4 entry=$5 width=$6
    local target=(--webidl --target wasm32-unknown-unknown)
    if [[ $ext == spv ]]; then target=(--api vulkan --shader-tools "$SDK" --target x86_64-pc-linux-gnu); fi
    "$TC" "$source" "${opts[@]}" "${target[@]}" --entry "$entry" --indexed-storage "$coord" --jobs "$width" -o "$out.$ext"
}
reject() {
    local source=$1 diagnostic=$2 coord=$3
    if emit "$ext" "$source" paired "$coord" "$entry" 1 >"$source.$ext.log" 2>&1; then
        echo "accepted invalid input $source" >&2; exit 1
    fi
    grep -F "$diagnostic" "$source.$ext.log"
    cmp "paired.$ext" "wide.$ext"
    cmp "paired.$ext.manifest" "wide.$ext.manifest"
}
entry=finalize_particle_commands
cp "$d/words.tower" paired.tower
grep '  paired.tower$' "$d/receipt.sha256" | sha256sum -c
if ! "$packages"; then
    sed -e '/^import tower;/a import library.graphics.compute_parameters;' \
        -e '/^export fn finalize/i [init(WordStoragePair){first_group: 0, first_binding: 1, second_group: 1, second_binding: 2}]' "$src" >structured.tower
elif [[ -n $structured ]]; then
    cp "$structured" structured.tower
fi
if [[ -f structured.tower ]]; then
    grep '  structured.tower$' "$d/receipt.sha256" | sha256sum -c
    record_source=structured.tower
else
    record_source="$d/record.tower"
    echo "Checking the Tower record fixture against the published Draw shader and manifest hashes."
fi
sed 's/= 1024;/= 1025;/' paired.tower >edited.tower
sed 's/second_binding: 2/second_binding: 1/' paired.tower >reused.tower
sed -e 's/first_group: 0, first_binding: 1, second_group: 1, second_binding: 2/second_binding: 1, second_group: 0, first_binding: 2, first_group: 1/' \
    -e 's/finalize_particle_commands(control: u32\*, commands: u32\*)/pack(commands: u32*, control: u32*)/' paired.tower >swapped.tower
sed 's/second_group: 1, second_binding: 2/second_group: 0, second_binding: 1/' paired.tower >duplicate.tower
sed 's/commands: u32\*/commands: u32**/; /var pass: u32/,$d' paired.tower >bad.tower
echo '}' >>bad.tower
sed 's/, commands: u32\*//; /var pass: u32/,$d' paired.tower >arity.tower
echo '}' >>arity.tower
for ext in wgsl spv; do
    for shader in paired edited reused; do
        emit "$ext" "$shader.tower" "$shader" 0:1 "$entry" 1
    done
    emit "$ext" "$record_source" structured 0:1 "$entry" 1
    emit "$ext" swapped.tower swapped 1:2 pack 1
    emit "$ext" paired.tower wide 0:1 "$entry" 4
    cmp "paired.$ext" "wide.$ext"
    cmp "paired.$ext.manifest" "wide.$ext.manifest"
    reject duplicate.tower 'duplicate storage descriptor coordinates' 0:1
    reject arity.tower 'two word-addressable storage pointers' 0:1
    reject bad.tower 'two word-addressable storage pointers' 0:1
    reject paired.tower 'first storage parameter differs' 0:2
done
for module in *.spv; do "$SDK/bin/spirv-val" --target-env vulkan1.1 "$module"; done

if "$packages"; then
    for shader in paired structured edited reused swapped wide; do
        for ext in spv wgsl spv.manifest wgsl.manifest; do
            awk -v file="$shader.$ext" '$2 == file' "$d/receipt.sha256" | sha256sum -c
        done
    done
    exit 0
fi

wasm() {
    "$TC" "$1" --jobs 1 --library --emit llvm-optimized --target wasm32-unknown-unknown -o "$2.ll"
    "${CC:-clang-19}" --target=wasm32 -O2 -nostdlib "$2.ll" "$(dirname "$TC")/share/tower/runtime-wasm32.ll" \
        -Wl,--no-entry,--export=finalize_particle_commands,--export=__heap_base,--export-memory,--allow-undefined,--gc-sections -o "$2.wasm"
}
wasm "$src" draw
node "$oracle" draw.wasm
"$d/record.sh" "$oracle" draw.wasm original
sha256sum -c <<'DIGESTS'
81babb698f0f694e90e570e01cce888b780320d8aab0405ee47d515aa755c66c  original/input.logical
83387ab330feff47f8ef04a3b5ff646ba199469b22a5a543c08f82026a658911  original/expected.logical
DIGESTS
wasm paired.tower words
node "$oracle" words.wasm
wasm edited.tower edited
if node "$oracle" edited.wasm >wrong-oracle.log 2>&1; then echo 'shader edit did not change the result' >&2; exit 1; fi
grep -q 'AssertionError' wrong-oracle.log
"$d/record.sh" "$oracle" edited.wasm edit edit
cmp original/input.bin edit/input.bin
if cmp -s original/expected.bin edit/expected.bin; then echo 'edited oracle returned stock bytes' >&2; exit 1; fi
cc=${CC:-clang-19}
"$cc" -O2 -ffunction-sections -fdata-sections -c "$(dirname "$TC")/share/tower/runtime-host-linux-x64.ll" -o runtime.o
objcopy --localize-symbol main runtime.o
"$TC" "$d/vulkan.tower" --library --jobs 1 --target x86_64-pc-linux-gnu --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower" -o vulkan.o
"$cc" --sysroot="${TOWER_SYSROOT:-/}" -Wl,--gc-sections vulkan.o runtime.o "${VULKAN_LOADER:--l:libvulkan.so.1}" "${ATOMIC_LIBRARY:--latomic}" -o vulkan
for shader in paired structured edited reused swapped; do
    binding=2; reference=original/expected.bin
    if [[ $shader == reused ]]; then binding=1; fi
    if [[ $shader == edited ]]; then reference=edit/expected.bin; fi
    ./vulkan "$shader.spv" original/input.bin "$shader.vulkan.bin" "$binding" | tee "$shader.vulkan.log"
    cmp "$reference" "$shader.vulkan.bin"
    node "$d/webgpu.mjs" "$shader.wgsl" original/input.bin "$reference" "$shader.webgpu.bin" "$binding" | tee "$shader.webgpu.log"
done
sha256sum *.spv *.wgsl *.manifest *.wasm original/*.bin edit/*.bin *.vulkan.bin *.webgpu.bin >SHA256SUMS
sha256sum -c SHA256SUMS
