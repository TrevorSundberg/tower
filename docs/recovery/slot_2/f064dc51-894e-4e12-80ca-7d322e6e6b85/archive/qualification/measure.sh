#!/bin/bash
set -euo pipefail
source build/qualification/host-env.sh
work=$PWD/build/profile
logs=$PWD/build/qualification
example=scaffolding/examples/vulkan_generated_draw
before=$work/before/$example
kit=$work/public-kit
mkdir -p "$before" "$kit/"{bin,lib,window_source/library}
# The base script resolves paths from its location. Give it identical input files.
git archive a8ad7de0608421ae3f1d671dbdd524cadef95468 scaffolding | tar -xC "$work/before"
ln -sf "$PWD/build/native/towerc" "$kit/towerc"
for f in bedrock tower foundation foundation_syntax types; do ln -sf "$PWD/scaffolding/$f.tower" "$kit/window_source/"; done
ln -sf "$PWD/scaffolding/library/sha256.tower" "$kit/window_source/library/"
ln -sf "$PWD/build/native/share/tower/runtime-host-linux-x64.ll" "$kit/window_source/"
ln -sf "$PWD/build/sdl-install/lib/libSDL3.so.0" "$kit/lib/"
for cpus in 0 0-3; do
    for trial in warm 1 2 3; do
        for impl in before after; do
            out=$work/$impl-out
            command=("$example/build")
            if [[ $impl = before ]]; then
                command=(env KIT="$kit" TOWERC="$PWD/build/native/towerc" VULKAN_LOADER="$PWD/build/deps/usr/lib/x86_64-linux-gnu/libvulkan.so.1" "$before/build")
            fi
            tag=$cpus-$trial-$impl
            /usr/bin/time -o "$logs/build-$tag.time" -f '%e %U %S %M' taskset -c "$cpus" "${command[@]}" "$out" > "$logs/build-$tag.log" 2>&1
            /usr/bin/time -o "$logs/run-$tag.time" -f '%e %U %S %M' taskset -c "$cpus" "$out/run" > "$logs/run-$tag.log" 2>&1
            for f in count.spv triangle.spv draw_color.spv frames.bin; do cmp "$out/$f" "$PWD/build/generated-draw/$f"; done
        done
    done
done
