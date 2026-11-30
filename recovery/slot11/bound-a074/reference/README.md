# Host 2 vertex-input handoff

Assignment b24818ca-f086-4e8d-9804-85d38b15e87b. Source bundle prerequisite
4eb4d966c32b80de1a5a7984ade7bc0355f28b04. The worker started on c9ffdb68
and rebased over two public documentation commits. Implementation f0d22c1c,
journal and review head 6626191d. Fetch the local bundle into an authorized
Tower checkout that contains the prerequisite.

```sh
git bundle verify /path/to/source.bundle
git fetch /path/to/source.bundle refs/heads/rendering/bound-vertex-color
git show --stat FETCH_HEAD
```

Verify the packet from its extracted root with `sha256sum -c SHA256SUMS`.
The ordinary compiler at build/native/towerc and adjacent resources are from
a clean documented source build. build/frozen contains the actual new SPIR-V,
disassembly, executable, CPU checker and two GPU frames (capture.rgba).
The two pinned shader hashes and every texel were checked again in that build.
The contract and direct commands are in
scaffolding/examples/shader_vertex_color/README.md at the review ref.
The project journal section “Bound vertex color on the native Vulkan
framebuffer” has the gate results, negative controls and timing table.

## Exact worker setup

The worker used its already-mounted NVIDIA driver and the Debian 12
packages in toolchain/inputs.sha256. Extract packages into a checkout-local
build/deps for the environment below. An ordinary system installation of
these dependencies also works.

```sh
mkdir -p build/deps
(cd build/deps && apt-get download spirv-tools libvulkan1 vulkan-validationlayers libegl1 vulkan-tools)
for pkg in build/deps/*.deb; do dpkg-deb -x "$pkg" build/deps; done
source build/env
TOWER_NATIVE_BUILD="$PWD/build/clean-native" TOWER_BUILD_JOBS=3 bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1
scaffolding/examples/shader_vertex_color/check build/frozen
(cd build/frozen && ./framebuffer replay.rgba && cmp replay.rgba capture.rgba)
```

The check script contains the stage compilation, signed rejection (exit 1),
link, hash and full-frame validation commands. The first diagnostic run lacked
libEGL and returned VK_ERROR_INCOMPATIBLE_DRIVER. The normal replay used
libegl1 and explicitly selected /etc/vulkan/icd.d/nvidia_icd.json.
The entry points, current shaders and runner are editable Tower.

The old window run used the SDL3 host closure from the rendering team's
49add9d8-4ab1-4e43-aa95-d735884711bb packet. Extract its linux/lib members
and check them against that packet's SHA256SUMS under build/old-window-deps,
then source build/receipt/window-env from the checkout root. Preserve a
separate c9ffdb68 source tree and ordinary build for the before controls.
The baseline compiler and all of its adjacent resources are in build/baseline.
Each clean runtime IR file records the build directory in its ModuleID
comment. The candidate packet includes its own clean-build resources.

```sh
source build/receipt/window-env
TOWERC="$PWD/build/baseline/towerc" build/base/scaffolding/examples/vulkan_generated_draw/build build/window-before --flat-draw
scaffolding/examples/vulkan_generated_draw/build build/window-after --flat-draw
build/window-after/run --flat-draw --adapter 0
scaffolding/examples/vulkan_generated_draw/check_usage build/window-after
build/window-after/run --adapter 0
```

## Evidence

- build/receipt/legacy and after hold the before/after modules for both
  targets at jobs 1 and 4. compare.sh records the interleaved timing commands.
  Start it with empty *-times.txt files for a fresh table. Each run checks its
  output. The 12 concurrent four-worker outputs are listed in stress.sha256.
- The WebGPU vertex was emitted with the same Tower entry and the flag
  `--target webgpu-spirv`. From build/receipt, run
  `node ../deps/package/bin/naga.mjs vertex-webgpu-spirv-1.spv vertex.wgsl`
  with the verified naga-wasi-cli 0.1.0 package extracted into build/deps.
  This is an offline translation run.
- controls/legacy-flat-frames.bin and legacy-generated-frames.bin hold the
  old window captures. controls/capture.rgba is the intentional missing-swap
  failure from controls/missing_swap.tower, compiled in place of the ordinary
  framebuffer.tower. missing-swap.log reports the first mismatched pixel.
- build/receipt/reference holds the two checksummed 3dd5f11f CPU sources and
  the c9ffdb68 hardware readback and sanitized controls. Use the framebuffer
  object's build and link commands with readback_fixture.tower as the source
  to replay the original 2×2 fixture. It requires no SPIR-V files.
- build/receipt/sanitizers.sh holds the compiler and host probe commands.
  Prepare the separate source-build directories with the following commands.
  After reproducing the ordinary check in build/run-final, run the script
  and inspect the individual status files. Compiler address/thread at both
  widths passed. Unfiltered GPU LSan and GPU TSan returned nonzero. The link
  maps, IR events, layer loader map and same-device controls are retained.

```sh
export PATH="/usr/lib/llvm-19/bin:$PATH"
for san in address thread; do
  cmake -S . -B "build/$san" -G Ninja -DTOWER_NATIVE=ON -DTOWER_SANITIZER="$san" \
    -DTOWER_COMPILER_JOBS=1 -DTOWER_BOOTSTRAP_COMPILER="$PWD/bootstrap/linux-x64/towerc" \
    -DCMAKE_PROJECT_scaffolding_INCLUDE="$PWD/cmake/TowerBackend.cmake" \
    -DLLVM_DIR="$(llvm-config-19 --cmakedir)" -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_COMPILER=/usr/lib/llvm-19/bin/clang -DCMAKE_CXX_COMPILER=/usr/lib/llvm-19/bin/clang++ \
    -DCMAKE_EXE_LINKER_FLAGS=-Wl,-Map,towerc.map
  cmake --build "build/$san" --target towerc -j3
done
```
