#!/usr/bin/env bash
# Rebuild the source-selected Linux executable, then run it from a fixture-only directory.
set -euo pipefail
out=$(realpath -m "${1:?usage: check_vulkan.sh NEW_DIRECTORY}")
here=$(cd "$(dirname "$0")" && pwd)
examples=$(dirname "$here")
sources=$(realpath "$here/../../..")
packet=$sources/../docs/evidence/scene_mip_5667ed65.tar.gz
mkdir "$out"
mkdir -p "$out"/{reference,build,bin,source/{scene_mip,temporal_halo/{scene_planes,working},array_mip}}
printf '%s  %s\n' 6053146a4bcbd4312cf28d381101457068a49e2fb040ab36a23ad345f0d20f5f "$packet" | sha256sum --strict -c -
tar xf "$packet" -C "$out/reference"
(cd "$out/reference" && sha256sum --strict --quiet -c SHA256SUMS)
src=$out/source
cp "$here/"{vulkan,sequence}.tower "$src/scene_mip/"
cp "$examples/array_mip/"{fixture,reduce,vulkan_level,vulkan_reduction}.tower "$src/array_mip/"
cp "$examples/temporal_halo/"{halo_address,fixture}.tower "$src/temporal_halo/"
cp "$examples/temporal_halo/working/"{math,working_color}.tower "$src/temporal_halo/working/"
cp "$examples/temporal_halo/scene_planes/"{vulkan_scene,neighborhood}.tower "$src/temporal_halo/scene_planes/"
input=$out/reference/inputs
export TOWER_SHADER_RESOURCES=$sources
native=(--jobs 1 --target x86_64-pc-linux-gnu --foundation "$sources/foundation.tower")
"$TOWERC" "$here/oracle.tower" --library "${native[@]}" -o "$out/oracle.o"
"$TOWERC" --link-executable "$out/oracle.o" "${native[@]}" --sysroot "${TOWER_SYSROOT:-/}" -o "$out/oracle"
for phase in quarter eighth omitted upload; do
    mode=$phase; scene=$input/expected.bin
    case $phase in omitted) mode=quarter; scene=$input/initial.bin;; upload) scene=$input/initial.bin;; esac
    "$out/oracle" "$mode" < "$scene" > "$out/$phase.bin"
    cmp "$out/$phase.bin" "$input/$phase.bin"
done
cat "$input/initial.bin" "$out/upload.bin" > "$out/initial.bin"
app=(make -C "$out/build" -f "$here/Makefile" "example=$src/scene_mip/" "sources=$sources" TARGET=x86_64-pc-linux-gnu)
build() {
    "${app[@]}" --trace install-vulkan "DESTDIR=$out/$1-install"
    "${app[@]}" -q vulkan
    for dep in "$src/scene_mip/sequence.tower" "$src/temporal_halo/scene_planes/neighborhood.tower" "$src/array_mip/reduce.tower"; do
        grep -Fq "$dep" "$out/build/vulkan.d"
    done
    cp "$out/$1-install/bin/scene_mip" "$out/bin/$1"
    cp "$out/build/vulkan.d" "$out/bin/$1.d"
}
run() (
    local binary=$1 name=$2 reference=$3
    mkdir "$out/$name"; cd "$out/$name"
    cp "$out/initial.bin" .
    unset SCENE_MIP_OMIT SCENE_MIP_DISCARD
    case $name in omitted) export SCENE_MIP_OMIT=1;; discard) export SCENE_MIP_DISCARD=1;; esac
    bash "$here/check_submission.sh" "$out/bin/$binary"
    cat "$out/reference/physical/$reference-"{0,1}.mapped > expected.mapped
    cmp expected.mapped vulkan.bin
    sha256sum vulkan.bin
)
supplier=$src/array_mip/reduce.tower
cmp "$supplier" "$input/quarter.tower"
build quarter
run quarter quarter quarter
sed -i 's/if include_scene {/if !include_scene {/' "$src/scene_mip/sequence.tower"
build without_scene
run without_scene without_scene omitted
cp "$here/sequence.tower" "$src/scene_mip/"
build restored_sequence
cmp "$out/bin/quarter" "$out/bin/restored_sequence"
run quarter omitted omitted
run quarter discard discard
cp "$input/eighth.tower" "$supplier"
build eighth
run eighth eighth eighth
refuse() {
    local phase=$1 error=$2 good=$3
    if "${app[@]}" install-vulkan "DESTDIR=$out/$good-install" > "$out/$phase.log" 2>&1; then
        echo "Accepted invalid mip $phase" >&2; exit 1
    fi
    grep -F "$error" "$out/$phase.log"
    cmp "$out/bin/$good.d" "$out/build/vulkan.d"
    cmp "$out/bin/$good" "$out/build/vulkan"
    cmp "$out/bin/$good" "$out/$good-install/bin/scene_mip"
}
sed -i 's/storage_image_binding(0, 21)/storage_image_binding(0, 740)/' "$supplier"
refuse rejected 'sampled and storage array bindings collide' eighth
install -m755 "$out/build/vulkan" "$out/bin/preserved"
run preserved preserved eighth
sed 's/image_binding(0, 740)/image_binding(0, 13)/;s/storage_image_binding(0, 21)/storage_image_binding(0, 9)/' "$input/quarter.tower" > "$supplier"
build remap
run remap remap quarter
sed -i 's/image_binding(0,/image_binding(2,/g' "$supplier"
build group
run group group quarter
sed -i 's/storage_image_binding(2,/storage_image_binding(1,/' "$supplier"
refuse split 'one sampled and one storage array binding in the same group' group
cp "$input/quarter.tower" "$supplier"
build restored
cmp "$out/bin/quarter" "$out/bin/restored"
run restored restored quarter
