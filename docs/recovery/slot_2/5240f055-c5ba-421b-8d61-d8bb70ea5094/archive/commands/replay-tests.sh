set -euo pipefail
source build/mac-perspective/env
cd "$w/replay"
reject() {
    local label=$1 status=0
    shift
    "$@" >"$e/refused-$label.log" 2>&1 || status=$?
    echo "$label exit=$status"
    test "$status" = 1
}
for phase in original edited resized; do
    case $phase in
        original) state=0; width=64; height=32; line=1;;
        edited) state=1; width=64; height=32; line=2;;
        resized) state=1; width=192; height=96; line=3;;
    esac
    awk -v last="$line" '{print} /^presented_edited_value=/ && ++n==last{exit}' "$w/perspective/traced/window.log" >app.stdout
    "$w/observer_replay" 1 "$state" "$width" "$height" <"$w/$phase.rgb" >"$e/$phase-observer.log"
    "$w/window_pixels" "$phase" <"$w/$phase.rgb" >"$e/$phase-check.log"
    reject "scene-$phase" "$w/observer_replay" 0 "$state" "$width" "$height" <"$w/$phase.rgb"
done
for spec in 'count s/bound_vertex_count=3/bound_vertex_count=6/' 'alias s/00005752f7e6b6a0/00005752f7ec34e0/' 'values s/values_sha256=ecc/values_sha256=abc/' 'positions s/positions_sha256=8844/positions_sha256=0000/'; do
    read -r label expr <<<"$spec"
    sed "$expr" "$w/perspective/traced/window.log" >app.stdout
    reject "$label" "$w/observer_replay" 1 1 192 96 <"$w/resized.rgb"
done
for mutation in adjacent affine clear green short; do
    reject "$mutation" "$w/window_pixels" original <"$w/perspective/mutations/$mutation.rgb"
done
{ cat "$w/original.rgb"; echo; } >trailing.rgb
reject trailing "$w/window_pixels" original <trailing.rgb
for extent in '128 64' '211 107'; do
    read -r width height <<<"$extent"
    awk -v w="$width" -v h="$height" '/^presented_vertex_width=/{print "presented_vertex_width="w;next} /^presented_vertex_height=/{print "presented_vertex_height="h;next} {print}' "$w/perspective/traced/window.log" >app.stdout
    "$w/extent_control" "$width" "$height" 1 0 >synth.rgb
    "$w/observer_replay" 1 1 "$width" "$height" <synth.rgb >"$e/synthetic-${width}x$height.log"
    "$w/extent_control" "$width" "$height" 1 1 >affine.rgb
    reject "affine-${width}x$height" "$w/observer_replay" 1 1 "$width" "$height" <affine.rgb
done
"$w/raster_controls" >"$e/cpu-contract.log"
cmp resized-swapped.rgba "$w/flat/resized-swapped.rgba"
