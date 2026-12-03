#!/usr/bin/env bash
# Retain the checked source, frontend result and both target diagnostics per probe.
set -euo pipefail
out=$(realpath -m "${1:?output directory}")
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "${TOWERC%/*}/share/tower")
mkdir -p "$out"
common=(--foundation "$src/foundation.tower" --providers "$src/library/graphics/providers/catalog.tower" --jobs 1 --emit shader --shader-stage fragment --entry present --shader-asset camera)
probe() {
    local name=$1 statement=$2 expected=$3 global=${4:-} predicate=${5:-}
    local dir="${work_source:-$out/$name}"
    mkdir -p "$dir"
    cp "$here"/{camera_frame,logc}.tower "$dir/"
    awk -v line="$statement" -v global="$global" -v predicate="$predicate" '/^\[uniform_binding/ && global {print global} /if \(flags & 268697600\) != 0/ && predicate {print "    if " predicate " {"; next} {print} /var flags = frame.info\[3\]/ && line {print "    " line}' "$here/camera_present.tower" > "$dir/source.tower"
    "$TOWERC" "$dir/source.tower" --jobs 1 --foundation "$src/foundation.tower" --emit foundation -o "$dir/foundation.tower.txt"
    for ext in wgsl spv; do
        local target=(--target wasm32-unknown-unknown --webidl)
        if [[ $ext == spv ]]; then target=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
        if "$TOWERC" "$dir/source.tower" "${common[@]}" "${target[@]}" -o "$dir/$name.$ext" > "$dir/$ext.log" 2>&1; then
            [[ $expected == pass ]] || { echo "Unexpected acceptance of $name for $ext" >&2; return 1; }
            cp "$dir/$name.$ext"{,.manifest} "$out/"
            if [[ $ext == spv ]]; then "$SDK/bin/spirv-val" --target-env vulkan1.1 "$dir/$name.spv"; fi
            echo "$name $ext accepted"
        else
            local status=$?
            if [[ $expected == pass ]]; then cat "$dir/$ext.log" >&2; return "$status"; fi
            [[ $status == 1 && ! -e $dir/$name.$ext && ! -e $dir/$name.$ext.manifest ]] || {
                echo "Unexpected failure status or stale product for $name.$ext ($status)" >&2; return 1;
            }
            grep -F "$dir/source.tower:" "$dir/$ext.log" | grep -F ": $expected" || return "$status"
            echo "$name $ext rejected ($status)"
        fi
    done
}
probe camera '' pass
probe raw_helper '' pass \
    'fn raw_requested(flags: u32): bool { return (flags & 268697600) != 0; }' 'raw_requested(flags)'
probe complement '' pass '' '(flags & 268697600) == 0'
work_source="$out/mask_edit"
probe edited_mask '' pass '' '(flags & 262144) != 0'
cp "$work_source/source.tower" "$work_source/edited.tower"
probe restored_mask '' pass
cmp "$work_source/source.tower" "$here/camera_present.tower"
unset work_source
for ext in wgsl spv wgsl.manifest spv.manifest; do
    cmp "$out/camera.$ext" "$out/restored_mask.$ext"
done
return_color='color.a = 1.0; return;'
probe slot_lane 'color.r = color.r + frame.vp[7];' pass
probe uniform_runtime 'var other = frame.info[x];' 'uniform array read requires an in-range literal index'
probe nested "if flags < y { if x < 3 { $return_color } $return_color }" pass
probe open_arm 'if flags < y { color.r = 1.0; }' pass
probe masked_ne "if (flags & 268697600) != 0 { $return_color }" pass
probe bare_ne "if flags != 0 { $return_color }" pass
probe equality "if flags == x { $return_color }" pass
probe div_literal "if (flags / 10) < y { $return_color }" pass
probe div_runtime "if (flags / y) < 10 { $return_color }" 'fragment divisor must be provably nonzero'
probe remainder "if (flags % 10) < y { $return_color }" pass
probe guarded_div "if y != 0 { if (flags / y) < 10 { $return_color } $return_color }" pass
probe zero_rem "if (flags % 0) < x { $return_color }" 'fragment divisor must be provably nonzero'
probe shift "if (flags >> x) < y { $return_color }" pass
probe runtime_and "if (flags & y) == x { $return_color }" pass
probe bit_and "if (flags & 65535) < y { $return_color }" pass
probe glyphs "if x < 13 { if glyphs[x] < flags { $return_color } $return_color }" pass \
    'var glyphs: u32[13] = {31599,11415,29671,29647,23497,31183,31215,29257,31727,31695,31140,31716,31183};'
probe unbounded_table "if glyphs[x] == 1 { $return_color }" 'fragment word table index must be provably in range' \
    'var glyphs: u32[2] = {3,4};'
probe outside_guard "if x < 2 { color.b = 1.0; } if glyphs[x] == 1 { $return_color }" 'fragment word table index must be provably in range' \
    'var glyphs: u32[2] = {3,4};'
probe unsafe_place "if (flags / place(x)) < y { $return_color }" 'fragment divisor must be provably nonzero' \
    'fn place(x: u32): u32 { if x < 2 { return 2; } return 0; }'
probe both_open 'if x < y { color.r = 1.0; } else { color.b = 1.0; }' pass
"$SDK/bin/spirv-cross" "$out/camera.spv" --reflect > "$out/camera.reflect.json"
jq -e '.ubos[0] as $u | $u.set==0 and $u.binding==30 and $u.block_size==128 and
    ([.types[$u.type].members[].offset]==[0,64,80,96,112]) and
    (.types[$u.type].members[-1] | .type=="uvec4" and .array==[1] and .array_stride==16) and
    (.images[0] | .set==1 and .binding==4 and .readonly and .format=="rgba16f") and
    (.separate_images[0] | .set==0 and .binding==298 and .type=="texture3D") and
    (.separate_samplers[0] | .set==0 and .binding==806)' "$out/camera.reflect.json"
"$SDK/bin/spirv-dis" "$out/camera.spv" -o "$out/camera.spvasm"
"$SDK/bin/spirv-dis" "$out/complement.spv" -o "$out/complement.spvasm"
grep -F 'OpIEqual ' "$out/complement.spvasm"
grep -F 'OpBitwiseAnd ' "$out/camera.spvasm"
grep -F 'OpINotEqual ' "$out/camera.spvasm"
grep -F 'uniform_data.m4[0][3]' "$out/camera.wgsl"
"$TOWERC" "$here/camera_frame.tower" --jobs 1 --foundation "$src/foundation.tower" --target wasm32-unknown-unknown -o "$out/camera_frame.wasm"
grep -F 'uniform_data.m0[1][3]' "$out/slot_lane.wgsl"
"$TOWERC" "$here/camera_cases.tower" --jobs 1 --foundation "$src/foundation.tower" --target wasm32-unknown-unknown -o "$out/camera_cases.wasm"
