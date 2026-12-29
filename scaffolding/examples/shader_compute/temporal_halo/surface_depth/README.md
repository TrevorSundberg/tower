# Active-effect temporal surface depth

The selected Tower function reads the scene, raw depth, optics and front images on device. Each 8×8 workgroup fills a 10×10 tile of four-component floats. The first 36 lanes load a second border texel. Every lane reaches the barrier before the screen and destination bounds tests. The center read uses the same depth function and then converts positive device depth to distance. The diagnostic RGBA32F output carries the winning encoded luminance, the clamped row-major motion pixel, the winning device depth and the center distance. Draw owns velocity lookup, the compact b953 block projection and integration with its original scene. [Draw source revision](https://github.com/TrevorSundberg/draw/tree/45c2e0f1cbedd3ce3d8d933781cc2850f6927341) · [Shipping compute shader](https://kinmenkill.com/game/shaders/taa.comp.wgsl)

| Resource | Vulkan set/binding | WebGPU group/binding | Contract exercised |
| --- | --- | --- | --- |
| Scene | 1/0 | 1/100 | Packed R11G11B10 float, integer XY, LOD zero |
| Raw depth | 1/2 | 1/164 | D32 depth aspect on Vulkan, R32Float on WebGPU, integer XY, LOD zero |
| Optics | 3/16 | 3/612 | Full-resolution RGBA32Float, integer XY, LOD zero |
| Front | 3/17 combined | 3/644 and sampler 3/817 | Quarter-resolution RGBA32Float, normalized pixel centers, linear min/mag/mip, clamp-to-edge, explicit LOD zero |
| Diagnostic output | 1/1 | 1/1 | One writable 2D view of layer 1, one mip |
| Environment | 0/5 storage | 0/5 storage | 1,296 bytes, far plane at byte 496. Values ≤1 select 80000. |
| Activity | 0/22 storage | 0/22 uniform | 42,752 bytes, activity at byte 496. Nonzero enables both optical reads. |
| Temporal | 0/14 storage | 0/14 uniform | 176 bytes. Jitter XY at 80/84 and screen width/height at 96/100. |
| Camera | 128-byte compute push range | 0/30 uniform | Camera right XYZ and aspect at 80–92. Up XYZ and tangent of half-FOV at 96–108. |

A resource wrapper binds one nominal image view. A checked pointer to the wrapper and a borrow of its view identify the same entry resource across helper calls. A filtered view requires a sampler coordinate. The Vulkan module uses combined descriptors for all four reads. The filtered WebGPU binding requires a device created with `float32-filterable`. The current compute interface supports up to eight read views, four input blocks, one RGBA32F destination and one fixed workgroup tile. Static shader packages do not encode this extended layout. The selector emits a module and manifest for each target.

## Pinned compiler and replay

The [Linux x86-64 kit](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-surface-depth-61e37c6f-linux-x64.tar.gz) includes the compiler from [Tower 61e37c6f](https://github.com/TrevorSundberg/tower/commit/61e37c6f7b87a5a63faecbee3374002c56d7964c), Tower resources, LLVM 19.1.7, SPIRV-Tools, both modules and manifests, SPIR-V disassembly, optimized native LLVM, and the five sets of CPU and device readbacks. Verify the [archive checksum](distribution.sha256) from the repository root. Its README gives the per-target invocation and the additional native/browser dependencies for physical replay.

```bash
sha256sum -c scaffolding/examples/shader_compute/temporal_halo/surface_depth/distribution.sha256
mkdir surface-depth
tar -xzf distributions/tower-surface-depth-61e37c6f-linux-x64.tar.gz -C surface-depth
(cd surface-depth && sha256sum --quiet -c SHA256SUMS)
```

## Run from source

Use Debian Linux x86-64, LLVM 19, SPIRV-Tools, and the Vulkan loader. Install the repository's Playwright dependency and choose a hardware WebGPU Chromium with float32 filtering. Set `TOWER_SYSROOT` and `TOWER_LLVM_ROOT` for an external toolchain. Set `VK_DRIVER_FILES` to select the intended ICD. Both scripts take new result directories.

```bash
set -euo pipefail
out=$(mktemp -d)
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/towerc" SDK="${VULKAN_SDK:-/usr}"
h=$PWD/scaffolding/examples/shader_compute/temporal_halo
bash "$h/build.sh" "$out/modules" "$h/surface_depth/select.tower"
bash "$h/surface_depth/check.sh" "$out/refusals"
export VULKAN_LOADER=/usr/lib/x86_64-linux-gnu/libvulkan.so.1
export CHROMIUM=/path/to/chrome-headless-shell
bash "$h/surface_depth/device.sh" "$out/modules" "$out/device"
```

The shared build selects `--symbol selected --shader-stage compute --shader-asset neighborhood --workgroup-size 8x8x1`. The targets are `--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"` and `--target wasm32-unknown-unknown --webidl`. The Vulkan module passes `spirv-val --target-env vulkan1.1`. The control script edits checked source, tests dimensions, view and block descriptor collisions, sampler metadata, workgroup size and resource aliases. A successful rebind changes the manifest coordinate. Each rejected edit preserves the prior module and manifest, and restoration must reproduce both hashes.

## Device results

Host 11 selected a discrete NVIDIA GeForce RTX 4060 Ti (10de:2805), NVIDIA 620.73.04. Vulkan reported optimal tiling flags 122243 for packed RGB and RGBA32F and 122371 for D32. RGBA32F included the sampled-image linear-filter bit. WebGPU used Chromium 159.0.8154.6, Dawn Vulkan, Lovelace, with `float32-filterable` enabled. Dawn rejected a 2D-array front view and rejected the filtering layout on a second device created without the feature.

The oracle generates independent 12×12 and 3×3 images and perturbs the optics and front separately. It computes clamped bilinear alpha from the quarter-resolution texels, evaluates the strict threshold and scans the neighborhood on the CPU. At (0,0) the product is exactly 0.25. Other coordinates exercise positive and zero optical distance, zero raw depth, clamped edges, camera rotation and jitter. The projection arithmetic is shared Tower source. Each backend returns 6,912 bytes per case. Vulkan waits for the queue fence and host visibility. WebGPU waits for submitted work and maps the row-padded readback before extracting all three layers. Buffers, views, samplers and pipeline stay live through completion.

The table counts the 1,728 output words at absolute f32 bit distances of 0 through 5. The expected guard words, motion indices and encoded luminances must match exactly. Each row has 144 correct motion choices and 1,152 intact guard words **on each backend**. The depth acceptance ceiling is seven ULP, drawn from the measured stock comparison. An initial ceiling of four failed on one center-distance word in the fallback-far case. All five cases use freshly generated texels.

| Case | Vulkan counts at 0,1,2,3,4,5 ULP | WebGPU counts at 0,1,2,3,4,5 ULP |
| --- | --- | --- |
| Active | 1609,85,18,14,2,0 | 1599,97,27,3,2,0 |
| Change one optics texel | 1610,84,18,14,2,0 | 1600,96,27,3,2,0 |
| Change one front texel | 1614,81,17,14,2,0 | 1605,92,26,3,2,0 |
| Inactive | 1704,24,0,0,0,0 | 1704,24,0,0,0,0 |
| Fallback far plane | 1600,101,16,6,4,1 | 1598,82,36,9,2,1 |

The original scene and private island comparison stay with Draw. Its previously recorded 18,900 taps and 7,484 winning choices describe a separate workload. The fresh fixture measures sampling as well as depth arithmetic. Draw's recorded alpha isolates the arithmetic. [Stock input layouts and fixture provenance](../scene_planes/README.md#native-vulkan-inputs)
