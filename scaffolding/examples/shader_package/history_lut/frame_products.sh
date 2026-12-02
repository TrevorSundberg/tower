#!/usr/bin/env bash
set -euo pipefail
out=$(realpath -m "${1:?output directory}")
here=$(cd "$(dirname "$0")" && pwd)
src=$(realpath "$here/../../..")
mkdir -p "$out"
copy=$(mktemp -d)
trap 'rm -rf -- "$copy"' EXIT
cp "$here"/{frame_present,frame_inputs,logc}.tower "$copy/"
module() {
    local artifact=$1 ext=$2
    local target=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then target=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    "$TOWERC" "$copy/frame_present.tower" --foundation "$src/foundation.tower" --providers "$src/library/graphics/providers/catalog.tower" --jobs 1 --emit shader "${target[@]}" --shader-stage fragment --entry present --shader-asset frame -o "$out/$artifact.$ext"
}
emit() {
    local artifact=$1
    for ext in wgsl spv; do module "$artifact" "$ext"; done
    "$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/$artifact.spv"
    "$SDK/bin/spirv-cross" "$out/$artifact.spv" --reflect > "$out/$artifact.reflect.json"
    "$SDK/bin/spirv-dis" "$out/$artifact.spv" -o "$out/$artifact.spvasm"
}
emit frame
sed -i 's/uniform_binding(0, 30)/uniform_binding(0, 19)/;s/color.r + frame.bias_r/color.r + frame.bias_b/;s/color.b + frame.bias_b/color.b + frame.bias_r/' "$copy/frame_present.tower"
emit swapped
for pair in 'frame 30' 'swapped 19'; do
    read -r name slot <<< "$pair"
    jq -e --argjson slot "$slot" '.ubos[0] as $u | (.ubos|length)==1 and $u.set == 0 and $u.binding == $slot and $u.block_size == 128 and
        ([.types[$u.type].members[].offset] == [0,16,32,36,40,44,48])' "$out/$name.reflect.json"
    grep -F "@group(0) @binding($slot) var<uniform>" "$out/$name.wgsl"
    grep -Fx "resource=uniform,group0,binding$slot,bytes128" "$out/$name.wgsl.manifest"
done
sed -i 's/uniform_binding(0, 19)/uniform_binding(0, 298)/' "$copy/frame_present.tower"
reject() {
    local diagnostic=$1
    for ext in wgsl spv; do
        if module rejected "$ext" > "$out/reject-$ext.log" 2>&1; then echo "Missing diagnostic $diagnostic ($ext)" >&2; exit 1; fi
        grep -F "$diagnostic" "$out/reject-$ext.log"
    done
}
reject 'uniform binding collides'
cp "$here/frame_present.tower" "$copy/"
sed -i 's/padding: f32\[20\]/padding: i32[20]/' "$copy/frame_inputs.tower"
reject 'uniform array needs aligned four-lane f32 or u32 slots'

# Independent of the uniform ABI: the PR 100 compiler can emit these two
# constant-add controls directly from its three-resource entry.
for order in rgb bgr; do
    red=0.125 blue=0.25
    if [[ $order == bgr ]]; then red=0.25 blue=0.125; fi
    sed -e "s/coordinate(color.r,/coordinate(color.r + $red,/" \
        -e "s/coordinate(color.b,/coordinate(color.b + $blue,/" \
        -e 's/coordinate(color.g,/coordinate(color.g - 0.0625,/' "$here/present.tower" > "$copy/frame_present.tower"
    TOWERC="${CONTROL_TOWERC:-$TOWERC}" module "constant_$order" spv
    "$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/constant_$order.spv"
done
