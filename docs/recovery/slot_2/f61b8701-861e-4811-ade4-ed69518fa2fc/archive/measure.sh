#!/usr/bin/env bash
set -euo pipefail
source .qualification/env
for jobs in 1 4; do
    cores=0
    if [[ $jobs == 4 ]]; then cores=0-3; fi
    out=$e/jobs-$jobs
    mkdir -p "$out"
    for spec in "vertex:vertex:vertex:vertex" "../shader_indirect/shaders/flat_fragment:fragment:pixel:fragment" "smooth_vertex:vertex:vertex:smooth_vertex" "smooth_fragment:fragment:pixel:smooth_fragment" "smooth_vertex:vertex:perspective:perspective_vertex"; do
        IFS=: read -r file stage entry name <<< "$spec"
        for i in 0 1 2 3; do
            /usr/bin/time -a -o "$e/modules.tsv" -f "$name $jobs $i %e %U %S %M" taskset -c "$cores" "$TOWERC" "$s/$file.tower" --target vulkan1.1 --shader-stage "$stage" --entry "$entry" --jobs "$jobs" -o "$out/$name.spv"
            cmp "$out/$name.spv" "$q/candidate/$name.spv"
        done
        spirv-val --target-env vulkan1.1 "$out/$name.spv"
        if [[ $name != perspective_vertex ]]; then cmp "$out/$name.spv" "$q/input/device/$name.spv"; fi
    done
done
for i in 0 1 2 3; do
    for mode in smooth perspective; do
        paths=(control-flat.rgba control-smooth.rgba)
        if [[ $mode == perspective ]]; then paths+=(control-perspective.rgba); fi
        cd "$q/candidate"
        /usr/bin/time -a -o "$e/timing.tsv" -f "$mode $i %e %U %S %M" taskset -c 0-3 ./framebuffer "${paths[@]}" > "$e/timing-$mode.log"
        cmp control-flat.rgba "$q/input/device/capture.rgba"
        cmp control-smooth.rgba "$q/input/device/smooth.rgba"
        if [[ $mode == perspective ]]; then cmp control-perspective.rgba perspective.rgba; fi
    done
done
