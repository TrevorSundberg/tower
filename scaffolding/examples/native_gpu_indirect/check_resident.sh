#!/usr/bin/env bash
# Run the logical-asset control and resident guest in separate working directories.
set -euo pipefail
build=$PWD
run=$(mktemp -d)
trap 'rm -rf "$run"' EXIT
cd "$run"
mkdir control
ln -s "$build/perspective_vertex.spv" "$build/smooth_fragment.spv" control/
(cd control && "$build/perspective.window" --small) > "$build/perspective-control.log" 2>&1 || { cat "$build/perspective-control.log"; exit 1; }
if grep -Ei 'VUID-|validation (error|warning)|SYNC-HAZARD' "$build/perspective-control.log"; then exit 1; fi
"$build/pixels" perspective < control/surface.rgba
mv control/surface.rgba control.rgba
rm -r control
for mode in draw format range alignment stage entry; do
    status=0
    log="$build/resident-$mode.log"
    cat "$build/perspective_vertex.spv" "$build/smooth_fragment.spv" > stages
    exec 3<stages
    rm stages
    TOWER_RESIDENT_REFUSE="$mode" "$build/resident.window" --small <&3 > "$log" 2>&1 || status=$?
    exec 3<&-
    cat "$log"
    if grep -Ei 'VUID-|validation (error|warning)|SYNC-HAZARD' "$log"; then exit 1; fi
    if [[ $mode == draw ]]; then
        test "$status" = 0
        "$build/pixels" perspective < surface.rgba
        cmp control.rgba surface.rgba
        mv surface.rgba "$build/resident.rgba"
    else
        test "$status" = 1
        test ! -e surface.rgba
        case "$mode" in
            format) reason='Vulkan graphics shader requires SPIR-V';;
            range|alignment) reason='invalid Vulkan graphics shader byte span';;
            stage) reason='SPIR-V 1.3 stage or device entry mismatch';;
            entry) reason='unsupported Vulkan device entry';;
        esac
        grep -Fxq "$reason" "$log"
    fi
done
sha256sum "$build/resident.rgba"
