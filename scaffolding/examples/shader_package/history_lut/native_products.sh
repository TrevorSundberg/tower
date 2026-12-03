#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=$(realpath -m "${1:?new output directory}")
mkdir "$out"
cd "$out"
cp "$here"/{native_present,native_blocks,native_sampled,native_extent_rgb,logc}.tower .
resources=${TOWERC%/*}/share/tower
common=(--foundation "$resources/foundation.tower" --bedrock "$resources/bedrock.tower" --jobs "${JOBS:-1}")
emit() {
    "$TOWERC" "$1" "${common[@]}" --providers "$resources/library/graphics/providers/catalog.tower" --emit shader \
        --shader-stage "${3:-fragment}" --entry "${4:-present}" --shader-asset camera --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$2"
}
for file in native_present native_sampled native_extent_rgb; do
    "$TOWERC" "$file.tower" "${common[@]}" --library --emit object --target x86_64-pc-linux-gnu -o "$file.o"
done
emit native_sampled.tower sample.spv
emit native_extent_rgb.tower dimensions.spv
emit native_present.tower present.spv
sed 's/(volume, 6,/(volume, 2,/g' native_present.tower > other.tower
emit other.tower other.spv
emit "${VERTEX_SOURCE:-$here/../../shader_fragment/triangle.tower}" vertex.spv vertex vertex
for file in sample present other vertex dimensions; do
    "$SDK/bin/spirv-val" --target-env vulkan1.1 "$file.spv"
    sha=$(sed -n 's/^sha256=//p' "$file.spv.manifest")
    printf '%s  %s.spv\n' "$sha" "$file" | sha256sum -c -
done
"$SDK/bin/spirv-dis" present.spv -o present.spvasm
"${SPIRV_CROSS:-$SDK/bin/spirv-cross}" present.spv --reflect > present.reflection.json
jq -e '
    . as $r | (.ssbos[]|select(.set==1)) as $c | (.ssbos[]|select(.set==0)) as $t |
    $r.types[$c.type].members as $cmd | $r.types[$t.type].members as $temporal |
    $r.types[.push_constants[0].type].members as $push |
    (.textures | map([.set,.binding,.type,(.array // [])]) | sort) == [[0,6,"sampler3D",[10]],[1,6,"sampler2D",[]]] and
    (.images|map([.set,.binding,.format,.readonly])) == [[1,4,"rgba16f",true]] and
    (.ssbos|length)==2 and [$c.binding,$c.block_size,$c.readonly,$t.binding,$t.block_size,$t.readonly]==[5,64,true,14,176,true] and
    ($cmd|map(.offset))==[0,20,32,48] and ($cmd[1:]|map(.type))==["uint","vec4","vec4"] and
    ($r.types[$cmd[0].type].members|map([.type,.offset]))==[["uint",0],["uint",4],["uint",8],["int",12],["uint",16]] and
    ($push|map([.type,.offset]))==[["mat4",0],["vec4",64],["vec4",80],["vec4",96],["uvec4",112]] and
    ($temporal|map(.offset))==[0,64,80,96,112,128,144,160] and $temporal[0].type=="mat4" and
    ($temporal[1:]|all(.type=="vec4")) and $push[0].matrix_stride==16 and $temporal[0].matrix_stride==16
' present.reflection.json
for variant in present other; do
    element=6
    [[ $variant == present ]] || element=2
    "$SDK/bin/spirv-opt" --unify-const "$variant.spv" -o "$variant.inspect.spv"
    "$SDK/bin/spirv-dis" --raw-id "$variant.inspect.spv" -o "$variant.inspect.spvasm"
    "${FILECHECK:-FileCheck}" "$here/native_extent.check" -DELEMENT="$element" < "$variant.inspect.spvasm"
done
cp present.spv active.spv
cp present.spv.manifest active.spv.manifest
refuse() {
    local label=$1 edit=$2 diagnostic=$3
    sed "$edit" native_present.tower > rejected.tower
    if emit rejected.tower active.spv >"$label.log" 2>&1; then echo "Expected refusal: $label" >&2; exit 1; else [[ $? == 1 ]]; fi
    grep -F "$diagnostic" "$label.log"
    cmp active.spv present.spv
    cmp active.spv.manifest present.spv.manifest
}
refuse collision 's/combined_volume_binding(0, 6/combined_volume_binding(1, 6/' 'bindings collide'
refuse runtime_index 's/sample_combined_volume_zero(volume, 6/sample_combined_volume_zero(volume, x/' 'in-range literal index'
refuse short_array 's/combined_volume_binding(0, 6, 10)/combined_volume_binding(0, 6, 6)/' 'in-range literal index'
refuse query_runtime_index 's/combined_volume_extent(volume, 6, 0)/combined_volume_extent(volume, x, 0)/' 'in-range literal index'
refuse query_outside 's/combined_volume_extent(volume, 6, 0)/combined_volume_extent(volume, 10, 0)/' 'in-range literal index'
refuse query_wrong_resource 's/combined_volume_extent(volume, 6, 0)/combined_volume_extent(bloom, 6, 0)/' 'Expected CombinedVolumeArray*'
refuse query_unbound 's/combined_volume_extent(volume, 6, 0)/combined_volume_extent(null, 6, 0)/' 'requires the bound array'
refuse query_runtime_axis 's/combined_volume_extent(volume, 6, 0)/combined_volume_extent(volume, 6, y)/' 'literal axis 0, 1 or 2'
refuse query_axis 's/combined_volume_extent(volume, 6, 2)/combined_volume_extent(volume, 6, 3)/' 'literal axis 0, 1 or 2'
refuse extent_axis 's/sampled_plane_extent(bloom, 1)/sampled_plane_extent(bloom, 2)/' 'literal axis 0 or 1'
refuse readonly '/var strength =/a\    commands.controls[1] = 0.0;' 'stage output'
refuse wrong_type 's/bloom: SampledFloat2D\*/bloom: ReadOnlyRgba16Float2D*/' 'Expected SampledFloat2D*'
sed -e 's/combined_volume_binding(0, 6, 10)/combined_volume_binding(2, 3, 8)/' \
    -e 's/export fn present(/export fn shade(/' \
    -e 's/bloom: SampledFloat2D\*, commands: Commands\*/commands: Commands*, bloom: SampledFloat2D*/' native_present.tower > moved.tower
emit moved.tower moved.spv fragment shade
"$SDK/bin/spirv-val" --target-env vulkan1.1 moved.spv
grep -Fx 'resource=combined-3d-filterable-float-array,group2,binding3,count8' moved.spv.manifest
cp native_blocks.tower original_blocks.tower
sed 's/fragment_storage(1, 5)/fragment_storage(1, 4)/' original_blocks.tower > native_blocks.tower
refuse block_collision '' 'native block descriptor bindings collide'
sed 's/padding: u8\[8\]/padding: u8[4]/' original_blocks.tower > native_blocks.tower
refuse misaligned '' 'misaligned native fragment block member'
mv original_blocks.tower native_blocks.tower
