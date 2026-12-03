#!/usr/bin/env bash
# Inputs use the verified a7c95aa1 archive layout. Edit a private supplier copy.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
sources=$(realpath "$here/../../..")
ref=$(realpath -e "${1:?usage: check_browser.sh SEALED_INPUTS NEW_RESULTS}")
out=$(realpath -m "${2:?supply a new results directory}")
: "${TOWERC:?set TOWERC to the absolute development compiler path}"
pins=$sources/../docs/evidence/rendering_compute_120a20e1.sha256
(cd "$ref" && sed -nE '/  resident\/(stock|eighth)\/[0-2]\/vulkan\.bin$/s/vulkan\.bin$/expected.bin/p' "$pins" | sha256sum --strict -c -)
mkdir "$out"
mkdir "$out/src" "$out/build"
cp "$here"/{browser,reduce,select}.tower "$out/src/"
app=(make -C "$out/build" -f "$here/Makefile" "example=$out/src/" "sources=$sources" TARGET=wasm32-unknown-unknown)
run() {
    local phase=$1 cases=$2 digest=$3
    local wgsl="$out/$phase.wgsl"
    "$TOWERC" "$out/src/select.tower" --foundation "$sources/foundation.tower" --providers "$sources/library/graphics/providers/catalog.tower" \
        --jobs 1 --target wasm32-unknown-unknown --webidl --emit shader --shader-stage compute --symbol selected \
        --shader-asset array_mip --workgroup-size 8x8x1 -o "$wgsl"
    printf '%s  %s\n' "$digest" "$wgsl" | sha256sum --strict -c -
    "${app[@]}"
    "${app[@]}" -q
    node "$here/check_browser.mjs" "$out/build/mip.wasm" "$ref/resident/$cases" "$wgsl" "$out/$phase"
    cp "$out/build/"mip.wasm{,.d} "$out/$phase/"
}
stock=0cbe56f6ba8b5e7848fc1d033ef83faa450191c522201e2774b0af03c3b2e785
run stock stock "$stock"
grep -Fq "$out/src/reduce.tower" "$out/build/mip.wasm.d"
sed -i 's/0\.25/0.125/' "$out/src/reduce.tower"
run eighth eighth 4cc5ec69324b1ed11d6025fd860e17928ef440a977073c5a0ad76a204254b8d0
sed -i 's/storage_image_binding(0, 21)/storage_image_binding(0, 740)/' "$out/src/reduce.tower"
if "${app[@]}" >"$out/rejection.log" 2>&1; then echo 'Accepted colliding array bindings' >&2; exit 1; fi
grep -F 'sampled and storage array bindings collide' "$out/rejection.log"
cmp "$out/eighth/mip.wasm" "$out/build/mip.wasm"
cmp "$out/eighth/mip.wasm.d" "$out/build/mip.wasm.d"
cp "$here/reduce.tower" "$out/src/"
run restored stock "$stock"
cmp "$out/stock/mip.wasm" "$out/restored/mip.wasm"
