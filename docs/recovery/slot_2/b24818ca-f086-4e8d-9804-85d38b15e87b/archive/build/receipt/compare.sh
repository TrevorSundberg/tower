#!/usr/bin/env bash
set -euo pipefail
source build/receipt/window-env
rec=$PWD/build/receipt
after=$PWD/build/native/towerc
before=$PWD/build/baseline/towerc
shaders=$PWD/scaffolding/examples/shader_indirect/shaders
bound=$PWD/scaffolding/examples/shader_vertex_color/vertex.tower
for target in vulkan1.1 webgpu-spirv; do
    for jobs in 1 4; do
        out="$rec/vertex-$target-$jobs.spv"
        "$after" "$bound" --target "$target" --shader-stage vertex --entry vertex --jobs "$jobs" -o "$out" --depfile "$out.d"
        spirv-val --target-env vulkan1.1 "$out"
        cmp "$out" build/run-final/vertex.spv
        spirv-dis "$out" -o "$out.dis"
    done
done
"$before" "$bound" --target vulkan1.1 --shader-stage vertex --entry vertex -o "$rec/before-unsupported.spv" >"$rec/before-unsupported.log" 2>&1 && exit 1
grep -F 'expected exported fn(i16, position*): void' "$rec/before-unsupported.log"
for jobs in 1 4; do
    cpus=0
    if [[ $jobs == 4 ]]; then cpus=0-3; fi
    for rep in warm 1 2 3 4; do
        arms=(before after)
        if [[ $rep == 2 || $rep == 4 ]]; then arms=(after before); fi
        for arm in "${arms[@]}"; do
            /usr/bin/time -a -o "$rec/compiler-times.txt" -f "$jobs $rep $arm %e %U %S %M" \
                taskset -c "$cpus" "${!arm}" "$shaders/flat_vertex.tower" --jobs "$jobs" --target vulkan1.1 --shader-stage vertex --entry vertex -o "$rec/timed.spv"
            cmp "$rec/timed.spv" "$rec/legacy/flat_vertex-vulkan1.1-$jobs.spv"
        done
        /usr/bin/time -a -o "$rec/compiler-times.txt" -f "$jobs $rep bound %e %U %S %M" \
            taskset -c "$cpus" "$after" "$bound" --jobs "$jobs" --target vulkan1.1 --shader-stage vertex --entry vertex -o "$rec/timed.spv"
        cmp "$rec/timed.spv" build/run-final/vertex.spv
    done
    taskset -c "$cpus" "$after" "$bound" --jobs "$jobs" --timings --target vulkan1.1 --shader-stage vertex --entry vertex -o "$rec/timed.spv" >"$rec/bound-timings-$jobs.log" 2>&1
done
for rep in warm 1 2 3 4; do
    arms=(before after)
    if [[ $rep == 2 || $rep == 4 ]]; then arms=(after before); fi
    for arm in "${arms[@]}"; do
        /usr/bin/time -a -o "$rec/window-times.txt" -f "$rep $arm %e %U %S %M" \
            taskset -c 0-3 "build/window-$arm/run" --flat-draw --adapter 0 >"$rec/window-$rep-$arm.log" 2>&1
        echo 'dc223cfce91fef50ab635a39824bde1fae120a39543c7d18cef23e7c1cd2d3c0  frames.bin' | (cd "build/window-$arm" && sha256sum -c)
    done
    (unset VK_INSTANCE_LAYERS; cd build/run-final; /usr/bin/time -a -o "$rec/bound-times.txt" -f "$rep %e %U %S %M" \
        taskset -c 0-3 ./framebuffer capture.rgba >"$rec/bound-$rep.log" 2>&1)
    echo 'be7e22ebe5c98f679e6ad235ae1f6dd225c9e473488b2cc0df87c9f720b92b08  build/run-final/capture.rgba' | sha256sum -c
done
