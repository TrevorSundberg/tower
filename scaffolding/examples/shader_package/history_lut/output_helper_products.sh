#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=$(realpath -m "${1:?fresh output directory}")
mkdir "$out"
cd "$out"
cp "$here"/{hud_present,camera_frame,logc,output_channels}.tower .
resources=${TOWERC%/*}/share/tower
compile() {
    local ext=$1
    local target=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then target=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    "$TOWERC" present.tower --foundation "$resources/foundation.tower" --providers "$resources/library/graphics/providers/catalog.tower" \
        --jobs "${JOBS:-1}" --emit shader --shader-stage fragment --entry present --shader-asset camera "${target[@]}" -o "active.$ext"
}
emit() {
    local name=$1 ext
    cp present.tower "$name.tower"
    for ext in spv wgsl; do
        compile "$ext"
        if [[ $ext == spv ]]; then "$SDK/bin/spirv-val" --target-env vulkan1.1 active.spv; fi
        cp "active.$ext" "$name.$ext"
        cp "active.$ext.manifest" "$name.$ext.manifest"
    done
}
compare() {
    local ext
    for ext in wgsl spv wgsl.manifest spv.manifest; do cmp "$1.$ext" "$2.$ext"; done
}
refuse() {
    local name=$1 message=$2 ext
    for ext in wgsl spv; do
        if compile "$ext" >"$name-$ext.log" 2>&1; then
            echo "unexpected acceptance of $name on $ext" >&2; exit 1
        else
            [[ $? == 1 ]] && grep -F "$message" "$name-$ext.log" || exit 1
        fi
    done
    compare active restored
}

cp hud_present.tower present.tower
emit inline
awk '/^\[uniform_binding/{print "fn opaque(color: FragmentColor*): void { color.a = 1.0; }"} /^    color.a = 1.0;$/ {print "    opaque(color);"; next} {print}' inline.tower >present.tower
emit alpha
compare alpha inline

# Move exactly the raw-arm stores, including their original expressions.
awk -v stores="$(sed -n '/^        color.r = fminf/,/^        color.a = 1.0;/p' inline.tower)" '
    /^\[uniform_binding/{print "fn clamp_raw(color: FragmentColor*): void {"; print stores; print "}"}
    /^        color.r = fminf/{print "        clamp_raw(color);"}
    /^        color\.[rgba] = (fminf|1.0)/{next} {print}' inline.tower >present.tower
emit raw
compare raw inline

sed '/^import camera_frame;/a import output_channels;' inline.tower |
    sed '/^    color.a = 1.0;/i\    route_channels(color, x % 3, color.r);' >present.tower
emit branch
sed -i 's/0\.25/0.75/' output_channels.tower
emit edited
cp "$here/output_channels.tower" .
emit restored
compare restored branch
sed -i '/^fn route_channels/i fn clear_alpha(pixel: FragmentColor*): void { pixel.a = 0.0; }' output_channels.tower
sed -i 's/dest.a = 0.0;/clear_alpha(dest);/' output_channels.tower
emit nested
compare nested branch
cp "$here/output_channels.tower" .
for ext in wgsl spv; do if cmp -s "branch.$ext" "edited.$ext"; then exit 1; fi; done

sed -i '/var dest = color;/a\    route_channels(color, column, old_red);' output_channels.tower
refuse recursive 'recursive fragment helper'
cp "$here/output_channels.tower" .
sed -i '/^fn route_channels/i extern fn not_defined(dest: FragmentColor*): void;' output_channels.tower
sed -i '/var dest = color;/a\    not_defined(dest);' output_channels.tower
refuse foreign 'direct defined void helper'
cp "$here/output_channels.tower" .
sed -i 's/route_channels(color,/route_channels(null,/' present.tower
refuse pointer "expected caller's fragment output"
sed '/^    load_rgba16float_texel/,$d' branch.tower >present.tower
cat >>present.tower <<'TOWER'
    color.r = 1.0;
    color.g = 1.0;
    color.b = 1.0;
    optional_alpha(color, x == 0);
    return;
}
fn optional_alpha(color: FragmentColor*, leave_early: bool): void {
    if leave_early { return; }
    color.a = 1.0;
}
TOWER
refuse missing_lane 'fragment must write all four color components on each return path'
cp branch.tower present.tower
emit recovered
compare recovered branch

# Independent inline control with both early exits expressed as fallthrough.
awk '/^    color.a = 1.0;/ {
    print "    var old_red = color.r;"
    print "    var column = x % 3;"
    print "    color.a = 0.0;"
    print "    color.r = 0.25;"
    print "    if column == 0 { color.g = color.r; } else {"
    print "        if column == 1 { color.g = old_red; color.r = color.g; } else { color.g = 1.0; }"
    print "    }"
} {print}' inline.tower >present.tower
emit control
sed -i 's/0\.25/0.75/' present.tower
emit control_edit
