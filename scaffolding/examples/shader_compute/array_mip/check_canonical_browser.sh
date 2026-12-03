#!/usr/bin/env bash
# Compare the live WebIDL import with standalone emission from the same supplier.
set -euo pipefail
out=$(realpath -m "${1:?usage: check_canonical_browser.sh NEW_RESULTS [EIGHTH_FIXTURE_ROOT]}")
here=$(cd "$(dirname "$0")" && pwd)
evidence=$here/../../../../docs/evidence
packed=$evidence/packed_vector_copies_d570a57e.tar.gz
companion=$evidence/canonical_mip_c02a39b1.tar.gz
compiler=$(realpath -e "${TOWERC:?set TOWERC to the Linux development compiler}")
export TOWER_SHADER_RESOURCES=$(dirname "$compiler")/share/tower
resources=$TOWER_SHADER_RESOURCES
mkdir "$out"
mkdir "$out/src" "$out/build"
packet=$evidence/canonical_mip_webidl_6e15b176.tar.gz
printf '%s  %s\n' e08dab3eb997e418dedf8b5c15c7536b48521c45db71b38af1a081a82460ca60 "$packet" | sha256sum --strict -c -
mkdir "$out/proof"
tar -xzf "$packet" -C "$out/proof"
(cd "$out/proof" && sha256sum --strict --quiet -c SHA256SUMS)
(cd "$here/../../../.." && sha256sum --strict -c "$out/proof/inputs/git.sha256")
supplier=$out/src/reduce.tower
cp "$here/browser.tower" "$out/src/"
tar -xOf "$packed" ./retained/reduce.tower > "$out/original.tower"
tar -xOf "$packed" ./retained/after.wgsl > "$out/quarter.reference.wgsl"
tar -xOf "$companion" ./tests/canonical.wgsl.manifest > "$out/reference.manifest"
(cd "$out" && sha256sum --strict -c - <<'PINS'
454dc5906022e67e28ceb482ce1e6bcd7e990233d3c2c4dde46561bede0f48b0  original.tower
3e99b525d5193fff6a2483e9e85b72b6b86ba37947432e9aa6dd3a1e174b991d  quarter.reference.wgsl
PINS
)
sed 's/bitcast<f32>(1048576000u)/bitcast<f32>(1040187392u)/' "$out/quarter.reference.wgsl" > "$out/eighth.reference.wgsl"
if cmp -s "$out/"{quarter,eighth}.reference.wgsl; then echo 'Missing quarter literal in reference' >&2; exit 1; fi
raw=$(realpath -e "${2:-$out/proof}")
eighth_cases=$raw/gpu/eighth
sed -nE '/  \.\/gpu\/eighth\/[012]\/(expected|initial)\.bin$/p' "$out/proof/SHA256SUMS" > "$out/fixtures.sha256"
[[ $(wc -l < "$out/fixtures.sha256") -eq 6 ]] || { echo 'Incomplete CPU fixture inventory' >&2; exit 1; }
(cd "$raw" && sha256sum --strict -c "$out/fixtures.sha256")

# The packet carries hashes for the quarter chains and raw eighth fixtures.
# Regenerate quarter bytes with the independent CPU oracle and verify both.
quarter_cases=$out/quarter_cases
mkdir -p "$quarter_cases"/{0,1,2}
"$compiler" "$here/oracle.tower" --target x86_64-pc-linux-gnu --jobs 1 --foundation "$resources/foundation.tower" \
    --cc "${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin/clang" --sysroot "${TOWER_SYSROOT:-/}" -o "$out/oracle"
for id in 0 1 2; do
    (cd "$quarter_cases/$id" && MIP_CASE=$id "$out/oracle")
    cmp "$quarter_cases/$id/initial.bin" "$eighth_cases/$id/initial.bin"
done
sed -E 's@retained/([012])\.bin@\1/expected.bin@;s@retained/@@' "$out/proof/inputs/d570a57e-raw.sha256" > "$out/quarter.sha256"
(cd "$quarter_cases" && sha256sum --strict -c "$out/quarter.sha256")

app=(make -C "$out/build" -f "$here/Makefile" "example=$out/src/" "sources=$resources"
    "TOWERC=$compiler" JOBS=1 TARGET=wasm32-unknown-unknown)
check() {
    local phase=$1 reference=$2 cases=$3 wgsl="$out/$1.wgsl"
    "${app[@]}" --trace mip.wasm
    "$compiler" "$supplier" --foundation "$resources/foundation.tower" --providers "$resources/library/graphics/providers/catalog.tower" \
        --jobs 1 --target wasm32-unknown-unknown --webidl --emit shader --shader-stage compute --entry reduce \
        --shader-asset array_mip --workgroup-size 8x8x1 --depfile "$out/$phase.d" -o "$wgsl"
    cmp "$reference" "$wgsl"
    sed "s/^sha256=.*/sha256=$(sha256sum "$reference" | cut -d' ' -f1)/" "${4:-$out/reference.manifest}" | cmp - "$wgsl.manifest"
    for dep in "$out/build/mip.wasm.d" "$out/$phase.d"; do
        grep -F "$supplier" "$dep" > /dev/null || { echo "Missing supplier in $dep" >&2; return 1; }
    done
    "${app[@]}" -q mip.wasm
    "${app[@]}" mip.wasm
    node "$here/check_browser.mjs" "$out/build/mip.wasm" "$cases" "$wgsl" "$out/$phase" "${5:---trace}"
    cp "$out/build/"mip.wasm{,.d} "$out/$phase/"
}

cp "$out/original.tower" "$supplier"
check quarter "$out/quarter.reference.wgsl" "$quarter_cases"
node "$here/check_browser.mjs" "$out/build/mip.wasm" "$quarter_cases" "$out/quarter.wgsl" "$out/discard" --discard
sed -i 's/bits(f32, 1048576000)/bits(f32, 1040187392)/' "$supplier"
tar -xOf "$companion" ./gpu/eighth/reduce.tower | cmp - "$supplier"
check eighth "$out/eighth.reference.wgsl" "$eighth_cases"
sed -i 's/binding: 21 })/binding: 740 })/' "$supplier"
if "${app[@]}" mip.wasm > "$out/collision.log" 2>&1; then echo 'Accepted colliding array bindings' >&2; exit 1; fi
grep -F 'sampled and storage array bindings collide' "$out/collision.log"
cmp "$out/eighth/mip.wasm" "$out/build/mip.wasm"
cmp "$out/eighth/mip.wasm.d" "$out/build/mip.wasm.d"

# Distinct groups are valid shader metadata but unsupported by this recorder.
sed 's/StorageImageBinding, { group: 0, binding: 21/StorageImageBinding, { group: 1, binding: 21/' "$out/original.tower" > "$supplier"
if "${app[@]}" mip.wasm > "$out/groups.log" 2>&1; then echo 'Accepted split mip groups' >&2; exit 1; fi
grep -F 'Mip recorder requires one sampled and one storage array binding in the same group' "$out/groups.log"
cmp "$out/eighth/mip.wasm" "$out/build/mip.wasm"
cmp "$out/eighth/mip.wasm.d" "$out/build/mip.wasm.d"

# Replay the independently qualified 13/9 edit with the identical application.
recorder=$evidence/array_mip_webgpu_recorder_7d150b94.tar.gz
printf '%s  %s\n' 74e7224c4f5639e1b6aa033aac544953b89845d89c39a22e302398feb85b4b19 "$recorder" | sha256sum --strict -c -
tar -xOf "$recorder" ./controls/slots.wgsl > "$out/remap.reference.wgsl"
tar -xOf "$recorder" ./controls/slots.wgsl.manifest > "$out/remap.reference.manifest"
sed -e 's/binding: 740 })/binding: 13 })/' -e 's/binding: 21 })/binding: 9 })/' "$out/original.tower" > "$supplier"
check remap "$out/remap.reference.wgsl" "$quarter_cases" "$out/remap.reference.manifest" --remap

cp "$out/original.tower" "$supplier"
check restored "$out/quarter.reference.wgsl" "$quarter_cases"
cmp "$out/quarter/mip.wasm" "$out/restored/mip.wasm"
cmp "$out/quarter/mip.wasm.d" "$out/restored/mip.wasm.d"
