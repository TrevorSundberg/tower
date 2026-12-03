#!/usr/bin/env bash
set -euo pipefail
out=$(realpath -m "${1:?output directory}")
here=$(cd "$(dirname "$0")" && pwd)
halo=$(dirname "$here")
src=$out/source/scene_planes
mkdir -p "$src" "$out/source/working"
cp "$halo/halo_address.tower" "$out/source/"
cp "$halo/working/"{math,working_color}.tower "$out/source/working/"
cp "$here/"{select,widths}.tower "$src/"
for variant in ordinary alternate border widths public_widths width_aliases lane_edit lane_edit_aliases; do
    cp "$here/"{neighborhood,widths}.tower "$src/"
    slot=164
    case $variant in
        public_widths|widths|width_aliases|lane_edit|lane_edit_aliases)
            if [[ $variant == public_widths ]]; then cp "$here/value_widths.tower" "$src/widths.tower"; fi
            if [[ $variant == lane_edit* ]]; then
                sed -i '/^fn add_triple/,/^}/s/o.y = l.y + r.y;/o.y = l.x + r.y;/' "$src/widths.tower"
            fi
            if [[ $variant == *_aliases ]]; then
                sed -i -e '/^import library.float_vectors;/a var Pair: type = f32_2;\nvar Triple: type = vec(f32, 3);' \
                    -e 's/o: f32_2\*/o: Pair*/g' \
                    -e 's/var xy: f32_2;/var xy: vec(f32, 2);/' -e 's/var rgb: f32_3;/var rgb: Triple;/' "$src/widths.tower"
            fi
            sed -i -e '/^import tower;/a import widths as shorter;' -e '/working.encode(&src);/a\    shorter.remap(\&src);' "$src/neighborhood.tower";;
        alternate)
            slot=173
            sed -i -e 's/1, 164/1, 173/' -e 's/\bsource\b/radiance/g' -e 's/\bdepth\b/auxiliary/g' "$src/neighborhood.tower";;
        border) sed -i 's/gx \* GroupEdge + 1, gy \* GroupEdge + 1/gx * GroupEdge, gy * GroupEdge/' "$src/neighborhood.tower";;
    esac
    dir=$out/$variant
    bash "$halo/build.sh" "$dir" "$src/select.tower"
    cp "$src/"{neighborhood,widths}.tower "$dir/"
    for ext in wgsl spv; do
        diff -u <(printf '%s\n' 'resource=sampled-2d-float,group1,binding100' \
            "resource=sampled-2d-float,group1,binding$slot" 'resource=storage-write-2d-rgba32float,group1,binding1') \
            <(grep '^resource=' "$dir/neighborhood.$ext.manifest")
    done
    if [[ $variant == widths || $variant == public_widths ]]; then
        for width in 2 3; do
            grep -E " = OpFAdd %v${width}float " "$dir/neighborhood.spvasm"
            grep -E " = OpVectorTimesScalar %v${width}float " "$dir/neighborhood.spvasm"
            grep -F ": vec${width}<f32>;" "$dir/neighborhood.wgsl"
        done
    fi
    if [[ $variant == lane_edit ]]; then
        if grep -Eq ' = OpFAdd %v3float ' "$dir/neighborhood.spvasm"; then
            echo "cross-lane addition was packed as a same-lane operation" >&2; exit 1
        fi
    fi
    if [[ $variant == *_aliases ]]; then
        reference=widths
        if [[ $variant == lane_edit_aliases ]]; then reference=lane_edit; fi
        for ext in wgsl spv wgsl.manifest spv.manifest; do cmp "$dir/neighborhood.$ext" "$out/$reference/neighborhood.$ext"; done
    fi
    test "$(grep -c OpImageFetch "$dir/neighborhood.spvasm")" = 2
    test "$(grep -c OpControlBarrier "$dir/neighborhood.spvasm")" = 1
done
for ext in wgsl spv; do
    opts=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then opts=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    for refusal in missing duplicate same_input same_output mixed_width lookalike_2 lookalike_3 cross_lane_2 cross_lane_3 tile_pointer side_effect; do
        prior=ordinary
        cp "$here/neighborhood.tower" "$src/"
        cp "$here/widths.tower" "$src/"
        case $refusal in
            lookalike_2|lookalike_3|cross_lane_2|cross_lane_3)
                prior=widths
                cp "$out/widths/neighborhood.tower" "$src/"
                width=${refusal##*_}
                fields='x: f32; y: f32;'
                helper=add_pair
                if [[ $width == 3 ]]; then fields+=' z: f32;'; helper=add_triple; fi
                if [[ $refusal == cross_lane_* ]]; then
                    sed -i "/^fn $helper(/,/^}/s/o.y = l.y + r.y;/o.y = l.x + r.y;/" "$src/widths.tower"
                    grep -Fq 'o.y = l.x + r.y;' "$src/widths.tower"
                    if [[ $width == 3 ]]; then prior=lane_edit; fi
                fi
                # Replace every use, so ordinary Tower calls are well typed.
                sed -i -e "s/f32_$width/Lookalike/g" -e "/^import library.float_vectors;/a struct Lookalike { $fields }" "$src/widths.tower"
                if [[ $ext == wgsl ]]; then
                    cp "$src/widths.tower" "$out/$refusal.tower"
                    "$TOWERC" "$src/widths.tower" --library --foundation "$TOWER_SHADER_RESOURCES/foundation.tower" --jobs 1 \
                        --emit foundation -o "$out/$refusal.foundation"
                fi
                diagnostic='requires a fixed f32 vector bound by the image protocol';;
            mixed_width)
                cp "$out/widths/neighborhood.tower" "$src/"
                sed -i 's/scale_triple(\&rgb, 2.0, \&rgb)/scale_triple(\&rgb, 2.0, \&xy)/' "$src/widths.tower"
                diagnostic='lanes3(f32)*';;
            tile_pointer)
                sed -i 's/working.encode(\&src);/working.encode(\&tile.texels[lane]);/' "$src/neighborhood.tower"
                diagnostic='complete function-local f32 vector';;
            side_effect)
                cp "$out/widths/neighborhood.tower" "$src/"
                sed -i -e '/^import library.float_vectors;/a extern fn extra_write(): void;' -e '/o.z = l.z + r.z;/a\    extra_write();' "$src/widths.tower"
                diagnostic='unsupported statement in a straight-line';;
            missing) sed -i '/^\[second_image_binding/d' "$src/neighborhood.tower"; diagnostic='require image_binding, second_image_binding and storage_image_binding';;
            duplicate) sed -i '/^\[second_image_binding/p' "$src/neighborhood.tower"; diagnostic='Duplicate attribute type';;
            same_input) sed -i 's/1, 164/1, 100/' "$src/neighborhood.tower"; diagnostic='binding collides';;
            same_output) sed -i 's/1, 164/1, 1/' "$src/neighborhood.tower"; diagnostic='binding collides';;
        esac
        module=$out/$prior/neighborhood.$ext
        sha256sum "$module" "$module.manifest" > "$out/$refusal-$ext.accepted"
        status=0
        "$TOWERC" "$src/select.tower" --foundation "$TOWER_SHADER_RESOURCES/foundation.tower" \
            --providers "$TOWER_SHADER_RESOURCES/library/graphics/providers/catalog.tower" --jobs 1 \
            --emit shader --shader-stage compute --symbol selected --shader-asset neighborhood --workgroup-size 8x8x1 \
            "${opts[@]}" -o "$module" > "$out/$refusal-$ext.log" 2>&1 || status=$?
        test "$status" = 1
        grep -F "$diagnostic" "$out/$refusal-$ext.log"
        sha256sum --quiet -c "$out/$refusal-$ext.accepted"
    done
done
