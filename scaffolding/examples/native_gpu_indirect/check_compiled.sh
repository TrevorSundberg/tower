#!/usr/bin/env bash
# The executable and the logical control render the same first frame.
set -euo pipefail
build=$PWD
run=$(mktemp -d)
trap 'rm -rf "$run"' EXIT
cd "$run"
mkdir logical
ln -s "$build"/{perspective_vertex,smooth_fragment}.spv logical/
(cd logical && "$build/perspective.window" --small) > "$build/compiled-control.log" 2>&1 || { cat "$build/compiled-control.log"; exit 1; }
"$build/compiled_perspective.window" --small </dev/null > "$build/compiled-draw.log" 2>&1 || { cat "$build/compiled-draw.log"; exit 1; }
cat "$build/compiled-draw.log"
if grep -Ei 'VUID-|validation (error|warning)|SYNC-HAZARD' "$build"/compiled-{control,draw}.log; then exit 1; fi
"$build/pixels" perspective < surface.rgba
cmp logical/surface.rgba surface.rgba
mv surface.rgba "$build/compiled.rgba"

# A different stage's complete receipt and an altered payload must both fail
# before a Tower module is published.
cp "$build/compiled_fragment.spv" damaged.spv
printf '\377' | dd of=damaged.spv bs=1 seek=24 conv=notrunc status=none
for pair in wrong_stage damaged; do
    code="$build/compiled_fragment.spv"
    receipt="$code.manifest"
    if [[ $pair == wrong_stage ]]; then receipt="$build/compiled_vertex.spv.manifest"; else code=damaged.spv; fi
    rc=0
    STAGE=fragment ENTRY=pixel ARTIFACT="$code" MANIFEST="$receipt" OUTPUT=refused.tower "$build/embed_graphics" > "$build/compiled-$pair.log" 2>&1 || rc=$?
    test "$rc" = 1
    grep -Fxq 'incompatible perspective package or bytes' "$build/compiled-$pair.log"
    test ! -e refused.tower
done
