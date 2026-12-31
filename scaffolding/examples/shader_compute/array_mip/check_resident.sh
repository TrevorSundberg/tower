#!/usr/bin/env bash
# Compare independently compiled CPU predictions and fenced Vulkan bytes through
# source edits in a private copy. Keep the requested output directory as evidence.
set -euo pipefail
out=$(realpath -m "${1:?new result directory}")
mkdir "$out"
here=$(cd "$(dirname "$0")" && pwd)
sources=$(realpath "$here/../../..")
src=$out/source
mkdir "$src" "$out/build"
cp "$here"/{fixture,oracle,reference,reduce,vulkan,vulkan_level,vulkan_reduction}.tower "$src/"
make_app=(make -C "$out/build" -f "$here/Makefile" "example=$src/" "sources=$sources")
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation VK_LAYER_VALIDATE_SYNC=1
export VK_LAYER_ENABLES=${VK_LAYER_ENABLES:+$VK_LAYER_ENABLES,}VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT

predict() {
    local phase=$1
    local args=(--foundation "$sources/foundation.tower" --target x86_64-pc-linux-gnu --jobs 1)
    if [[ -n ${TOWER_LLVM_ROOT:-} ]]; then args+=(--cc "$TOWER_LLVM_ROOT/bin/clang"); fi
    if [[ -n ${TOWER_SYSROOT:-} ]]; then args+=(--sysroot "$TOWER_SYSROOT"); fi
    "$TOWERC" "$src/oracle.tower" "${args[@]}" -o "$out/oracle"
    for variant in 0 1 2; do
        mkdir -p "$out/$phase/$variant"
        (cd "$out/$phase/$variant" && MIP_CASE=$variant "$out/oracle" && sha256sum expected.bin)
    done
}

capture() {
    local phase=$1
    local image=$out/build/vulkan
    objcopy --dump-section ".tower.spirv=$out/$phase/package.bin" "$image" /dev/null
    local slots
    read -ra slots < <(od -An -N12 -tu4 "$out/$phase/package.bin")
    [[ ${slots[*]} == "${2:-0 740 21}" ]] || { echo "Unexpected array header: ${slots[*]}" >&2; exit 1; }
    tail -c +13 "$out/$phase/package.bin" > "$out/$phase/resident.spv"
    "$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/$phase/resident.spv"
    local args=(--foundation "$sources/foundation.tower" --target x86_64-pc-linux-gnu --jobs 1)
    "$TOWERC" "$src/reduce.tower" --library "${args[@]}" -o "$out/reduce.o"
    "$TOWERC" "$here/cpu.tower" "${args[@]}" --link "$out/reduce.o" --cc "${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin/clang" \
        --sysroot "${TOWER_SYSROOT:-/}" -o "$out/cpu"
    for variant in 0 1 2; do (
        cd "$out/$phase/$variant"
        MIP_CASE=$variant "$out/cpu" < initial.bin > cpu.bin
        cmp expected.bin cpu.bin
        MIP_CASE=$variant strace -f -qq -e trace=%file -o files.trace "$image" > device.log 2>&1
        grep -F '(hardware)' device.log
        grep -Fx 'fence=signaled' device.log
        if grep -Ei 'VUID-|validation warning|validation error|SYNC-HAZARD|failed to find layer' device.log ||
            grep -Ei '\.(tower|spv|wgsl|manifest)"' files.trace; then exit 1; fi
        cmp expected.bin vulkan.bin
        sha256sum vulkan.bin
    ); done
    "${make_app[@]}" -q vulkan
    "${make_app[@]}" vulkan
}

predict stock
"${make_app[@]}" vulkan
capture stock
(cd "$out/stock" && sha256sum --strict -c - <<'PINS'
9fd33fffd40f57928fa1a5594c72aab03cdabd61ca2075e32c70e7c470c29e64  0/vulkan.bin
bbbe4be047161f71e5b4d311e77acf4b404f28862e6ad1ef32f2ab6e2cff1826  1/vulkan.bin
33f49ad8f4c36a6b66f5a8eba1def01b351099e4ecd3b448cef60103f2b787e1  2/vulkan.bin
PINS
)
printf '%s  %s\n' e639f0e8813da87ee61d3e210eca8c25329dedac80c4ddcfbd20f59bc827968c "$out/stock/resident.spv" | sha256sum -c -
sha256sum "$out/build/vulkan" > "$out/stock.sha256"
grep -F "$src/reduce.tower" "$out/build/vulkan.d" > /dev/null

# Remap both descriptors to set 2 without changing any texels.
sed -i 's/image_binding(0, 740)/image_binding(2, 13)/;s/storage_image_binding(0, 21)/storage_image_binding(2, 9)/' "$src/reduce.tower"
predict remap
"${make_app[@]}" vulkan
capture remap '2 13 9'
for variant in 0 1 2; do cmp "$out/stock/$variant/vulkan.bin" "$out/remap/$variant/vulkan.bin"; done
cp "$here/reduce.tower" "$src/"

# Change the independent reference before building the edited producer.
sed -i 's/\* 0\.25;/* 0.125;/' "$src/reference.tower"
sed -i 's/1048576000/1040187392/' "$src/oracle.tower"
predict eighth
sed -i 's/0\.25/0.125/' "$src/reduce.tower"
"${make_app[@]}" vulkan
capture eighth
if cmp -s "$out/stock/resident.spv" "$out/eighth/resident.spv"; then echo 'shader edit did not rebuild' >&2; exit 1; fi
sha256sum "$out/build/vulkan" > "$out/eighth.sha256"

sed -i 's/storage_image_binding(0, 21)/storage_image_binding(0, 740)/' "$src/reduce.tower"
if "${make_app[@]}" vulkan > "$out/refused.log" 2>&1; then echo 'accepted colliding bindings' >&2; exit 1; fi
grep -F 'sampled and storage array bindings collide' "$out/refused.log"
sha256sum -c "$out/eighth.sha256"

cp "$here"/{reduce,reference,oracle}.tower "$src/"
predict restored
"${make_app[@]}" vulkan
capture restored
cmp "$out/stock/resident.spv" "$out/restored/resident.spv"
sha256sum -c "$out/stock.sha256"
