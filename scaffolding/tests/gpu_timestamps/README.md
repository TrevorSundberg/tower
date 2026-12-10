# GPU timestamp contract fixture

[timed_indirect.tower](timed_indirect.tower) is the shared indirect frame with
GPU timestamps around its compute and render passes. It compiles unchanged for
every provider of `library.graphics.gpu`. A native host calls
`record_timed_indirect` from its frame script; the browser appends that call to
the project entry.

## Headless Vulkan

The headless host waits for the fence, hashes the complete 720 × 450 RGBA8 capture and compares it with the CPU fixture. The Khronos validation and synchronization layers must report zero warnings and errors. The indirect example's Makefile builds and validates the three shaders from their Tower sources. On this Linux host, run the reference and hardware checks in separate output directories.

```sh
recipe="$PWD/scaffolding/examples/native_gpu_indirect/Makefile"
mkdir -p build/gpu_timestamps/{hardware,software}
VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json make -C build/gpu_timestamps/hardware -f "$recipe" check-timestamps
VK_DRIVER_FILES=/usr/share/vulkan/icd.d/lvp_icd.x86_64.json make -C build/gpu_timestamps/software -f "$recipe" check-timestamps
```

Results on December 10, 2026 (Linux 5.15, Debian 12, Vulkan loader 1.3.239):

| Run | Device | Driver | Period | Compute pass | Render pass | Pixels | Validation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| hardware | NVIDIA GeForce RTX 4060 Ti, vendor 0x10DE device 0x2805, Vulkan 1.4.357 | NVIDIA 620.73.04 | 1 ns | 2,464 ns | 280,448 ns | match | 0 |
| software | llvmpipe (LLVM 15.0.6, 256 bits), CPU | Mesa 22.3.6 | 1 ns | 93,360,617 ns | 50,733,519 ns | match | 0 |

The software row is a reference for correctness only. Its durations include
lavapipe's first-use shader compilation and are not performance evidence.

## Browser WebGPU

The desktop shared-canvas case in `playground/tests/browser/graphics-projects.spec.mjs` executes the same source, checks one triangle pixel and one clear pixel on the presented frame, and records its configured device, backend, driver and four ordered ticks in `timed-frame.json`. Devices lacking the timestamp feature must report the named refusal.

## Windows and macOS

The D3D12 indirect matrix includes the `timed` case. The Windows runner compares the fenced RGBA8 image and guarded indirect packet with the existing CPU oracles. The macOS window runner executes `timed.window` against the same pixel digest. Both providers check tick order after completion. The Linux build covers the x64 COFF and arm64 Mach-O objects. Native Windows and macOS runs are pending.

## Range rules

`bootstrap/linux-x64/towerc --test scaffolding/library/graphics/timestamp_range_test.tower --jobs 1 --test-details --foundation scaffolding/foundation.tower`
checks the boundary, resolve-range and ordering rules shared by the explicit
providers.
