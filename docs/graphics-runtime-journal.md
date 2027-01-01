# Graphics runtime journal

## Related work on Temporal resource lifetimes

The [CPU texture experiment](journal/2026-12-31.md#test-a-late-texture-dependency-with-cpu-image-pages)
tests a proposed connection between Temporal and the persistent device
API. Track the allocation generation and the writer of each active
row span. A late upload can take over the same pixels without changing
their bits. Retain the new writer and keep in-flight storage alive
through completion. An upload barrier alone cannot establish reuse.

The next device test should run the same overlap, cancellation and
slot-reuse sequence through a real submission. Compare exact readback
and untouched guard bytes. See [external call decisions](temporal-opcode.md#external-call-decisions)
for the proposed publication contract. The CPU test makes no GPU claim.

## 2026-12-10 Graphics assignment

The Draw renderer at revision `3d34bef8864eb411828fc2da47cfe2574738a0b2` still performs the following graphics work directly in C or JavaScript backend code.

| Area | Draw-owned direct work | Tower common-library coverage at start |
| --- | --- | --- |
| Device and queue | Vulkan instance, physical-device selection, queue/device creation, WebGPU adapter/device request | Backend-specific Tower providers and Vulkan frame owner |
| Swapchain and presentation | Vulkan surface, swapchain acquire/present/recreation, WebGPU canvas configuration and present copy | Vulkan presentation modules and browser frame provider |
| Buffers | Vulkan buffer/memory allocation, uploads, barriers and copies, WebGPU `createBuffer`, queue writes and copies | `GpuBuffer`, buffer copy, usage/range checks and readback on Vulkan, WebGPU, D3D12 and Metal |
| Textures | Vulkan image/memory/view allocation and `vkCmdCopyBufferToImage`/`vkCmdCopyImageToBuffer`, WebGPU `createTexture`, `writeTexture`, texture copies and views | No common `GpuTexture` resource or buffer↔texture copy operations. Backend-specific upload helpers exist |
| Pipelines and bindings | Vulkan descriptor layouts/sets, graphics/compute pipelines and direct binding, WebGPU layouts/groups/pipelines | Common buffer pipeline and pass API, with provider implementations |
| Render passes | Vulkan dynamic rendering and barriers, WebGPU render pass encoders and bundles | Common render pass API for the acquired frame |
| Compute | Vulkan compute pipelines, dispatch and indirect dispatch, WebGPU compute passes and dispatch | Common compute pass and dispatch API |
| Readback | Vulkan image/buffer staging and mapped completion, WebGPU `copyTextureToBuffer` and mapped buffers | Common buffer expectations. Texture readback is backend-specific |
| Timing queries | Vulkan query pools and timestamp writes/results, WebGPU timestamp query set and resolve/map | No common timing-query contract |

The selected slice is the missing common texture resource and buffer↔texture copy contract. It is deliberately limited to one 2D layer, one mip, and `rgba8unorm`/`R8G8B8A8_UNORM` so that the same byte-level operation can run on each provider without shader compilation.

### Contract under implementation

A frame creates a 2D texture with explicit width, height, format and usage. A copy from a `GpuBuffer` to the texture accepts a byte pitch and validates the active rectangle. A copy from that texture to a `GpuBuffer` uses the same pitch. The texture and buffers stay owned by the frame through submission completion. A caller registers expected bytes in the destination buffer. The provider reports a failed command, map, validation or device completion without changing caller-owned expectations.

The contract fixture uses a 2×2 texture, a 256-byte WebGPU-compatible row pitch, non-zero source and destination offsets, eight active RGBA8 bytes per row, and guard bytes around both rows. It checks both active rows and every untouched guard byte.

### Evidence and limitations

The browser fixture was compiled with `bootstrap/linux-x64/towerc ... --target wasm32-unknown-unknown --webidl --cc clang-19` and completed in Chromium with adapter `NVIDIA GeForce RTX 4060 Ti`, vendor `nvidia`, architecture `lovelace`, device `0x2805`. It checked 4 pixels and 2 rows and completed queue submission and readback. This is hardware evidence and is separate from any software adapter run.

The native Vulkan fixture was compiled with the Linux x64 Vulkan target, `clang-19`, `libvulkan.so.1` and `libatomic.so.1`. It selected the discrete hardware adapter `NVIDIA GeForce RTX 4060 Ti`, vendor ID `4318`, device ID `10245`, driver `NVIDIA 620.73.04`, UUID `b19c442c295158d9dda54afd59491e5c`, and graphics queue family `0`. Submission, fence completion, mapped readback, guard bytes and active pixels passed with `validation_warnings_errors=0`.

The common texture-shape contract also compiled for `x86_64-pc-windows-msvc --api d3d12` and `aarch64-apple-darwin --api metal`. Those device runs were not made because this machine is Linux x64. D3D12 and Metal resource execution remains pending on their native hosts.

## Jenkins recipe qualification

The complete isolated recipe was run on the staged source tree before this journal entry with `PATH=/usr/lib/llvm-19/bin:/opt/node-v22.23.5-linux-x64/bin:$PATH`, `TOWER_BUILD_JOBS=7`, `TOWER_NATIVE_BUILD=/tmp/tower-native-graphics/native`, and `TOWER_CORE_TEST_BUILD=/tmp/tower-native-graphics/core`. Core checks passed in 121 seconds. The release stages passed through bootstrap comparison, IDE, linker handoffs, portable and threaded reactors, the LLVM reactor, native and target links, site packaging, platform handoffs, 535 Node tests with 533 passing and two skipped, 215 Playwright tests with two skipped, and deployment verification of 233 assets. The sequential run took 2397 seconds because the budget-seven recipe does not overlap platform, Node and browser stages. The browser lane selected four workers. The staged source and focused contract checks remain recorded above. A final recipe run will use the warmed caches and the reconciled journal tree before commit.
