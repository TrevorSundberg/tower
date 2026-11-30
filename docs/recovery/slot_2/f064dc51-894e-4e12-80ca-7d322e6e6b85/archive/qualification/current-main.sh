#!/bin/bash
set -euxo pipefail
source build/qualification/host-env.sh
logs=$PWD/build/qualification
ref=4cf76750ea6c1d1cc8a5d2ea47153cb5c0849663
replay=$PWD/build/main-check
mkdir -p "$replay"
git archive "$ref" | tar -xC "$replay"
example=scaffolding/examples/vulkan_generated_draw
git diff --exit-code 47b59fb8^ "$ref" -- "$example"
git archive 47b59fb8 "$example" | tar -xC "$replay"
cmp "$example/build_env" "$replay/$example/build_env"
cd "$replay"
export TOWER_NATIVE_BUILD="$replay/build/cmake-native" TOWER_BUILD_JOBS=4
bash playground/scripts/build-native.sh > "$logs/current-main-native.log" 2>&1
scaffolding/examples/vulkan_generated_draw/build build/generated-draw
build/generated-draw/run --adapter 0
scaffolding/examples/vulkan_generated_draw/check_usage build/generated-draw
sha256sum build/native/towerc build/native/share/tower/runtime-host-linux-x64.ll build/generated-draw/{count.spv,triangle.spv,draw_color.spv,frames.bin}
