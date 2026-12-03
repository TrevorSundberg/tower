#!/usr/bin/env bash
# Exercise the flattened Foundation supplier through the shipping ELF recipe.
set -euo pipefail
out=$(realpath -m "${1:?new result directory}")
here=$(cd "$(dirname "$0")" && pwd)
sources=$(realpath "$here/../../..")
packet=$sources/../docs/evidence/packed_vector_copies_d570a57e.tar.gz
mkdir "$out"
mkdir "$out/src" "$out/build"
cp "$here"/{fixture,vulkan,vulkan_level,vulkan_reduction}.tower "$out/src/"
tar -xOf "$packet" ./retained/reduce.tower > "$out/original.tower"
tar -xOf "$packet" ./retained/after.spv > "$out/reference.spv"
tar -xOf "$packet" ./mip/stock/reduce.spv.manifest | sed '/^sha256=/d' > "$out/reference.layout"
supplier=$out/src/reduce.tower
cp "$out/original.tower" "$supplier"
export TOWER_SHADER_RESOURCES=$sources
make_app=(make -C "$out/build" -f "$here/Makefile" "example=$out/src/" "sources=$sources" "TOWERC=${TOWERC:?}" JOBS="${JOBS:-1}")
direct=("$TOWERC" "$supplier" --foundation "$sources/foundation.tower" --providers "$sources/library/graphics/providers/catalog.tower"
    --jobs "${JOBS:-1}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "${SDK:?}" --emit shader --shader-stage compute
    --entry reduce --shader-asset array_mip --workgroup-size 8x8x1 --depfile "$out/direct.d" -o "$out/direct.spv")

compare() {
    local phase=$1
    "${make_app[@]}" --trace vulkan
    "${direct[@]}"
    objcopy --dump-section ".tower.spirv=$out/$phase.package" "$out/build/vulkan" /dev/null
    read -ra slots < <(od -An -N12 -tu4 "$out/$phase.package")
    [[ ${slots[*]} == "0 740 21" ]] || { echo "Unexpected canonical array header: ${slots[*]}" >&2; exit 1; }
    tail -c +13 "$out/$phase.package" > "$out/$phase.spv"
    cmp "$out/direct.spv" "$out/$phase.spv"
    grep -Fx "sha256=$(sha256sum "$out/$phase.spv" | cut -d' ' -f1)" "$out/direct.spv.manifest"
    sed '/^sha256=/d' "$out/direct.spv.manifest" | cmp "$out/reference.layout" -
    for dep in "$out/build/vulkan.d" "$out/direct.d"; do grep -F "$supplier" "$dep" > /dev/null; done
    "${make_app[@]}" -q vulkan
    "${make_app[@]}" vulkan
}

compare canonical
cmp "$out/canonical.spv" "$out/reference.spv"
cp "$out/direct.spv.manifest" "$out/original.manifest"
sha256sum "$out/build/vulkan" > "$out/original.sha256"

sed -i 's/bits(f32, 1048576000)/bits(f32, 1040187392)/' "$supplier"
compare eighth
if cmp -s "$out/canonical.spv" "$out/eighth.spv"; then echo 'ignored scale edit' >&2; exit 1; fi
sha256sum "$out/build/"{vulkan,vulkan.d} "$out/"{direct.spv,direct.spv.manifest,direct.d} > "$out/accepted.sha256"

sed -i 's/binding: 21 })/binding: 740 })/' "$supplier"
for path in resident standalone; do
    cmd=("${direct[@]}")
    if [[ $path == resident ]]; then cmd=("${make_app[@]}" vulkan); fi
    if "${cmd[@]}" > "$out/$path-refused.log" 2>&1; then echo "$path accepted colliding bindings" >&2; exit 1; fi
    grep -F 'sampled and storage array bindings collide' "$out/$path-refused.log"
    sha256sum --strict -c "$out/accepted.sha256"
done

cp "$out/original.tower" "$supplier"
compare restored
cmp "$out/canonical.spv" "$out/restored.spv"
cmp "$out/original.manifest" "$out/direct.spv.manifest"
sha256sum --strict -c "$out/original.sha256"
