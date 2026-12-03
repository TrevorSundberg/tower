#!/usr/bin/env bash
# An existing output directory could contain a stale module or readback.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=$(realpath -m "${1:?new check directory}")
mkdir "$out"
cp -r "$here" "$out/source"
src=$out/source
cd "$out"
bash "$src/build.sh" stock
files=(atlas.spv atlas.spv.manifest atlas.wgsl atlas.wgsl.manifest)
cp -r stock candidate
for edit in collision other_sample other_storage duplicate_attr fake_sample fake_storage missing_metadata read_only; do
    for api in vulkan webgpu; do
        name=native
        if [[ $api == webgpu ]]; then name=browser; fi
        entry=$src/$name.tower
        case $edit in
            collision) sed -i 's/second_storage_image_binding(1, 6)/second_storage_image_binding(0, 24)/' "$entry"; reason='collides';;
            other_sample) sed -i -E 's/second_image_binding\(0, [0-9]+\)/second_image_binding(1, 4)/' "$entry"; reason='collides';;
            other_storage) sed -i 's/second_storage_image_binding(1, 6)/second_storage_image_binding(1, 4)/' "$entry"; reason='collides';;
            duplicate_attr) sed -i '/^\[second_image_binding/i [image_binding(2, 13)]' "$entry"; reason='duplicate attribute';;
            fake_sample) sed -i '/^\[image_binding/i struct OtherSampled {}' "$entry"
                sed -i 's/indirect: SampledFloat2DArray/indirect: OtherSampled/; /array_load_lod(indirect/d' "$entry"
                reason='same checked type';;
            fake_storage) sed -i '/^\[image_binding/i struct OtherWritable {}' "$entry"
                sed -i 's/dst_indirect: WriteRgba16Float2DArray/dst_indirect: OtherWritable/; /array_half_.*dst_indirect/d' "$entry"
                reason='nominal writable';;
            missing_metadata) sed -i '/^\[second_image_binding/d' "$entry"; reason='two sampled';;
            read_only) sed -i '/    var entry =/i\    tree.entry_index = x;' "$entry"; reason='unsupported\|read-only\|operand\|binding';;
        esac
        if bash "$src/build.sh" candidate "$api" > "$edit-$api.log" 2>&1; then echo "unexpected acceptance: $edit $api" >&2; exit 1; fi
        grep -i "$reason" "$edit-$api.log"
        for file in "${files[@]}"; do cmp "stock/$file" "candidate/$file"; done
        cp "$here/$name.tower" "$entry"
    done
done
sed -i 's/direct.a = weight \* 0.25/direct.a = weight * 0.5/' "$src/reduction.tower"
bash "$src/build.sh" edit
for file in atlas.spv atlas.wgsl; do if cmp -s "stock/$file" "edit/$file"; then echo "unchanged edit: $file" >&2; exit 1; fi; done
cp "$here/reduction.tower" "$src/"
bash "$src/build.sh" restored
for file in "${files[@]}"; do cmp "stock/$file" "restored/$file"; done
