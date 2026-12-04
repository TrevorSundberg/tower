#!/usr/bin/env bash
# Compile through the normal selector, reject bad edits in place, restore and compare.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
halo=$(dirname "$here")
out=$(realpath -m "${1:?new output directory}")
mkdir "$out"
src=$out/source/surface_depth
mkdir -p "$src" "$out/source/working"
cp "$here"/{select,neighborhood,depth}.tower "$src/"
cp "$halo/halo_address.tower" "$out/source/"
cp "$halo/working"/{working_color,math}.tower "$out/source/working/"
export TOWER_SHADER_RESOURCES=${TOWER_SHADER_RESOURCES:-$(dirname "$TOWERC")/share/tower}
bash "$halo/build.sh" "$out" "$src/select.tower"
args=(--foundation "$TOWER_SHADER_RESOURCES/foundation.tower" --providers "$TOWER_SHADER_RESOURCES/library/graphics/providers/catalog.tower"
      --emit shader --symbol selected --shader-asset neighborhood --shader-stage compute --workgroup-size 8x8x1 --jobs 1)
for ext in spv wgsl; do
    opts=(--target wasm32-unknown-unknown --webidl)
    if [[ $ext == spv ]]; then opts=(--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"); fi
    module=$out/neighborhood.$ext
    sha256sum "$module" "$module.manifest" >"$out/$ext.sha256"
    for change in dimension collision block_collision sampler sampler_collision group_size alias rebind; do
        cp "$here/neighborhood.tower" "$src/"
        selected_args=("${args[@]}")
        case $change in
            block_collision) sed -i 's/image_binding(3, 612)/image_binding(0, 5)/;s/native_plane_binding(3, 16)/native_plane_binding(0, 5)/' "$src/neighborhood.tower";;
            sampler_collision)
                [[ $ext == wgsl ]] || continue
                sed -i 's/sampler_binding(3, 817)/sampler_binding(3, 612)/' "$src/neighborhood.tower";;
            group_size) selected_args=("${args[@]/8x8x1/1x1x1}");;
            dimension) sed -i 's/struct Optics { view: SampledFloat2D;/struct Optics { view: SampledFloat2DArray;/' "$src/neighborhood.tower";;
            collision) sed -i 's/image_binding(3, 612)/image_binding(1, 100)/;s/native_plane_binding(3, 16)/native_plane_binding(1, 0)/' "$src/neighborhood.tower";;
            sampler) sed -i 's/ \[sampler_binding(3, 817)\]//' "$src/neighborhood.tower";;
            alias) sed -i '/var far = math.far_plane/i\    var changed = \&depth.view; changed = \&optics.view;' "$src/neighborhood.tower";;
            rebind) sed -i 's/image_binding(3, 612)/image_binding(2, 613)/;s/native_plane_binding(3, 16)/native_plane_binding(2, 19)/;s/\&optics.view, \&front.view/optical_view, \&front.view/g; /var far = math.far_plane/i\    var optical_view = \&optics.view;' "$src/neighborhood.tower";;
        esac
        status=0
        "$TOWERC" "$src/select.tower" "${selected_args[@]}" "${opts[@]}" -o "$module" >"$out/$change.$ext.log" 2>&1 || status=$?
        if [[ $change == rebind ]]; then
            ((status == 0))
            coord=613; [[ $ext == spv ]] && coord=19
            grep -E "resource=.*group2,binding${coord}$" "$module.manifest"
        else
            ((status == 1)) || { echo "unexpected exit $status for $change $ext" >&2; exit 1; }
            case $change in
                collision|block_collision|sampler_collision) expect='bindings collide';;
                group_size) expect='bound workgroup planes require 8x8x1';;
                sampler) expect='sampler binding';;
                alias) expect='unsupported Foundation statement';;
                dimension) expect='SampledFloat2D';;
            esac
            grep -E "$expect" "$out/$change.$ext.log"
            sha256sum -c --quiet "$out/$ext.sha256"
        fi
    done
    cp "$here/neighborhood.tower" "$src/"
    "$TOWERC" "$src/select.tower" "${args[@]}" "${opts[@]}" -o "$module"
    sha256sum -c --quiet "$out/$ext.sha256"
done
