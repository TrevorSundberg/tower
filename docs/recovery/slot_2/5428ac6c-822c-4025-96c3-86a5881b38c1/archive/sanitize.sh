#!/usr/bin/env bash
set -euo pipefail
root=$PWD
for s in address thread; do
 dir="$root/.trial/$s"
 out="$root/.trial/results/$s"
 mkdir -p "$out"
 cmake -S . -B "$dir" -G Ninja -DTOWER_NATIVE=ON \
  -DTOWER_SANITIZER="$s" -DTOWER_BOOTSTRAP_COMPILER="$root/bootstrap/linux-x64/towerc" \
  -DCMAKE_PROJECT_scaffolding_INCLUDE="$root/cmake/TowerBackend.cmake" -DLLVM_DIR="$(llvm-config-19 --cmakedir)" \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=clang-19 -DCMAKE_CXX_COMPILER=clang++-19 -DTOWER_COMPILER_JOBS=1 \
  -DCMAKE_EXE_LINKER_FLAGS="-Wl,-Map,$dir/link.map" >"$out/configure.log" 2>&1
 cmake --build "$dir" --target towerc --parallel 4 > "$out/build.log" 2>&1
 gzip -c "$dir/link.map" >"$out/link.map.gz"
 awk '/^define .*tower.fn.compute_expression\(/,/^}/' "$dir/tower-driver-$s.ll" | rg -m8 '__[at]san' >"$out/instrumentation.txt" || test -s "$out/instrumentation.txt"
 for j in 1 4; do
  for stage in smooth scaled; do
   entry=pixel; if [[ $stage == scaled ]]; then entry=attenuate; fi
   "$dir/towerc" "scaffolding/examples/shader_vertex_color/${stage}_fragment.tower" --target vulkan1.1 \
    --shader-stage fragment --entry "$entry" --jobs "$j" -o "$out/$stage-$j.spv" >"$out/$stage-$j.log" 2>&1
   cmp "$out/$stage-$j.spv" "$root/.trial/results/vulkan1.1-$stage-$j.spv"
  done
 done
done
