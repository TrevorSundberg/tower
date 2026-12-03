#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=$(realpath -m "${1:?fresh output directory}")
mkdir "$out"
cd "$out"
cp "$here"/{hud_present,camera_frame,logc}.tower .
src=${TOWERC%/*}/share/tower
compile() {
    local ext=$1
    local target=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then target=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    "$TOWERC" hud_present.tower --foundation "$src/foundation.tower" --providers "$src/library/graphics/providers/catalog.tower" \
        --jobs "${JOBS:-1}" --emit shader --shader-stage fragment --entry present --shader-asset camera "${target[@]}" -o "active.$ext"
}
emit() {
    local name=$1 ext
    for ext in wgsl spv; do
        compile "$ext"
        if [[ $ext == spv ]]; then "$SDK/bin/spirv-val" --target-env vulkan1.1 active.spv; fi
        cp "active.$ext" "$name.$ext"
        cp "active.$ext.manifest" "$name.$ext.manifest"
    done
}
emit hud
sed -i 's/31695/31694/' hud_present.tower
emit edited
cp "$here/hud_present.tower" .
emit restored
sed -i 's/>> shift/>> (shift + 32)/' hud_present.tower
emit wrapped
cp "$here/hud_present.tower" .
# A runtime uniform subscript must fail without replacing the selected product.
sed -i 's/frame.info\[3\]/frame.info[x]/' hud_present.tower
for ext in wgsl spv; do
    cp "restored.$ext" "active.$ext"
    cp "restored.$ext.manifest" "active.$ext.manifest"
    if compile "$ext" >"refusal-$ext.log" 2>&1; then
        echo "unexpected acceptance of runtime uniform index" >&2; exit 1
    else
        [[ $? == 1 ]] && grep -F 'uniform array read requires an in-range literal index' "refusal-$ext.log" || exit 1
    fi
    cmp "active.$ext" "restored.$ext"
    cmp "active.$ext.manifest" "restored.$ext.manifest"
done
cp "$here/hud_present.tower" .
for ext in wgsl spv; do
    cmp "hud.$ext" "restored.$ext"
    cmp "hud.$ext.manifest" "restored.$ext.manifest"
    if cmp -s "hud.$ext" "edited.$ext"; then echo "unchanged glyph product $ext" >&2; exit 1; fi
done
