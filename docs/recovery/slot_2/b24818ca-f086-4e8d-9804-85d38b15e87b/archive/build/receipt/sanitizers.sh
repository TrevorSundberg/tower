#!/usr/bin/env bash
set -eu
source build/env
rec=$PWD/build/receipt
gpu=$PWD/build/run-final
for san in address thread; do
    compiler=$PWD/build/$san
    cp "$compiler/sanitizer-objects.tsv" "$rec/$san-objects.tsv"
    rg 'tower_work_host.o|tower-compiler-memory|runtime-allocate.o|tower-driver.o|tower_allocate|pthread_create|tower_worker_launch' "$compiler/towerc.map" >"$rec/$san-link.txt"
    for sym in vertex_interface vertex_module word_shader; do
        sed -n "/^define .*@tower.fn.$sym(/,/^}/p" "$compiler/tower-driver-$san.ll" | rg -m1 "__asan_report|__tsan_(unaligned_)?(read|write)" >>"$rec/$san-events.txt"
    done
    for jobs in 1 4; do
        set +e
        "$compiler/towerc" scaffolding/examples/shader_vertex_color/vertex.tower --jobs "$jobs" --target vulkan1.1 --shader-stage vertex --entry vertex -o "$rec/$san-$jobs.spv" >"$rec/$san-$jobs.log" 2>&1
        rc=$?
        set -e
        echo "$rc" >"$rec/$san-$jobs.status"
        if [[ $rc = 0 ]]; then cmp "$rec/$san-$jobs.spv" "$gpu/vertex.spv"; fi
    done
    "$compiler/bin/instrument_llvm" "$san" "$gpu/framebuffer.ll" "$gpu/framebuffer-$san.ll" >"$rec/$san-fixture-build.log"
    sed -n '/^define .*@tower.fn.check_frames(/,/^}/p' "$gpu/framebuffer-$san.ll" | rg -m1 '__asan_report|__tsan_(unaligned_)?(read|write)' >>"$rec/$san-events.txt"
    clang -O1 -c "$gpu/framebuffer-$san.ll" -o "$gpu/framebuffer-$san.o"
    clang -fsanitize="$san" "$gpu/framebuffer-$san.o" "$gpu/runtime.o" "$VULKAN_LOADER" -Wl,--gc-sections,-Map,"$gpu/framebuffer-$san.map" -latomic -o "$gpu/framebuffer-$san"
    set +e
    (cd "$gpu" && ./framebuffer-"$san" capture-"$san".rgba) >"$rec/$san-frame.log" 2>&1
    rc=$?
    set -e
    echo "$rc" >"$rec/$san-frame.status"
    if [[ $rc = 0 ]]; then cmp "$gpu/capture-$san.rgba" "$gpu/capture.rgba"; fi
done
