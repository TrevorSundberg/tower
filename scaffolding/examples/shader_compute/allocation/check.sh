#!/usr/bin/env bash
# Replay with a qualified Linux kit and either the local cases or Draw's pinned fixture.
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$d/../../.." && pwd)
: "${TC:?set TC to the absolute path to the qualified towerc}"
: "${SDK:?set SDK to a Vulkan SDK containing bin/spirv-as, spirv-val and spirv-dis}"
out=${1:?usage: check.sh NEW_OUTPUT_DIR [allocate-cases.bin]}
fixture=${2:-}
if [[ -n $fixture ]]; then fixture=$(realpath "$fixture"); fi
mkdir "$out"
cd "$out"
if [[ -n $fixture ]]; then
    cp -- "$fixture" input.bin
    echo "a9f2342d38fb0ce4db3fc8ace432ad3a1773a8ad3b78d5d2bb6a753f3c06a216  input.bin" | sha256sum -c
fi
stage=(--emit shader --shader-stage compute --shader-asset words --workgroup-size 1x1x1
       --entry allocate_effect_slot --providers "$(dirname "$TC")/share/tower/library/graphics/providers/catalog.tower")
emit() {
    local source=$1 coordinate=$2 dest=$3 jobs=$4
    "$TC" "$source" "${stage[@]}" --indexed-storage "$coordinate" --jobs "$jobs" --target wasm32-unknown-unknown --webidl -o "$dest.wgsl"
    "$TC" "$source" "${stage[@]}" --indexed-storage "$coordinate" --jobs "$jobs" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$dest.spv"
}
source="$d/allocate.tower"
sed 's/storage_binding: 1, storage_offset: 0/storage_binding: 951, storage_offset: 126626256/' "$source" >compact.tower
sed 's/\* 30.0/* 29.0/' "$source" >edit.tower
emit "$source" 0:1 ordinary 1
emit compact.tower 0:951 compact 1
emit edit.tower 0:1 edited 1
emit "$source" 0:1 wide 4
for ext in wgsl spv; do
    cmp "ordinary.$ext" "wide.$ext"
    cmp "ordinary.$ext.manifest" "wide.$ext.manifest"
    if cmp -s "ordinary.$ext" "edited.$ext"; then echo "source edit lost in $ext" >&2; exit 1; fi
done
for stem in ordinary compact edited; do
    "$SDK/bin/spirv-val" --target-env vulkan1.1 "$stem.spv"
    "$SDK/bin/spirv-dis" "$stem.spv" -o "$stem.spvasm"
    FileCheck "$d/stores.check" --check-prefix=SPV --implicit-check-not=OpStore <"$stem.spvasm"
    FileCheck "$d/stores.check" --check-prefix=WGSL '--implicit-check-not={{^words_main.* = }}' <"$stem.wgsl"
done
native=(--library --target x86_64-pc-linux-gnu --jobs 1 --foundation "$src/foundation.tower" --bedrock "$src/bedrock.tower")
cc=${CC:-clang-19}
flags=(--sysroot="${TOWER_SYSROOT:-/}")
"$cc" "${flags[@]}" -O2 -ffunction-sections -fdata-sections -c "$(dirname "$TC")/share/tower/runtime-host-linux-x64.ll" -o runtime.o
objcopy --localize-symbol main runtime.o
for program in cases vulkan; do
    "$TC" "$d/$program.tower" "${native[@]}" -o "$program.o"
    "$cc" "${flags[@]}" -Wl,--gc-sections "$program.o" runtime.o "${VULKAN_LOADER:--l:libvulkan.so.1}" "${ATOMIC_LIBRARY:--latomic}" -o "$program"
done
if [[ -z $fixture ]]; then ./cases generate >input.bin; fi
./cases guarded-input <input.bin >guarded-input.bin
./cases frame-control <input.bin >frame-control.bin
./cases expected <input.bin >expected.bin
if [[ -n $fixture ]]; then
    sha256sum -c <<'DIGESTS'
0428fbb0f96fa5c855cf01a625055bf2fee2c556abb20c8f431347267067c503  frame-control.bin
d816545a1a38aabad8ec1ddcf3980439458eb031725fb220392666b7b190823d  guarded-input.bin
5ac79aa9b91fe7082d85b2f75c5b40ba9a2c0ea59ab29b5908cef5c8173a8093  expected.bin
DIGESTS
fi
guarded_digest=$(sha256sum guarded-input.bin)
./cases guest <input.bin >cpu.bin
cmp cpu.bin expected.bin
mkdir edited-source
cp edit.tower edited-source/allocate.tower
cp "$d/cases.tower" "$d/packet.tower" edited-source/
"$TC" edited-source/cases.tower "${native[@]}" -o edited-cpu.o
"$cc" "${flags[@]}" -Wl,--gc-sections edited-cpu.o runtime.o -o edited-cpu
./edited-cpu guest <input.bin >edited.expected
if cmp -s edited.expected expected.bin; then echo 'source edit failed to change a selected slot' >&2; exit 1; fi
for stem in ordinary compact edited; do
    layout=ordinary; reference=expected.bin
    if [[ $stem == compact ]]; then layout=compact; fi
    if [[ $stem == edited ]]; then reference=edited.expected; fi
    ./vulkan "$stem.spv" input.bin "$stem.vulkan" "$layout" | tee "$stem.vulkan.log"
    cmp "$reference" "$stem.vulkan"
    node "$d/webgpu.mjs" "$stem.wgsl" input.bin "$reference" "$stem.webgpu" "$layout" "${guarded_digest%% *}" | tee "$stem.webgpu.log"
done
sha256sum *.spv *.wgsl *.manifest *.bin *.vulkan *.webgpu
