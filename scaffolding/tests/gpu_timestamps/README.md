# GPU timestamp contract fixture

[timed_indirect.tower](timed_indirect.tower) is the shared indirect frame with
GPU timestamps around its compute and render passes. It compiles unchanged for
every provider of `library.graphics.gpu`. A native host calls
`record_timed_indirect` from its frame script; the browser appends that call to
the project entry.

## Headless Vulkan

Build the native development compiler first, or set `SHADER_TOWERC` to one
that emits Vulkan 1.1 stages. From the repository root:

```sh
bash scaffolding/tests/gpu_timestamps/check_vulkan.sh build/gpu_timestamps \
  hardware=/etc/vulkan/icd.d/nvidia_icd.json \
  software=/usr/share/vulkan/icd.d/lvp_icd.x86_64.json
```

Each `LABEL=ICD` argument runs the fixture once with `VK_DRIVER_FILES` set to
that manifest; with no argument the loader's default selection runs once. The
host enables `VK_LAYER_KHRONOS_validation` with synchronization validation and
requires zero messages. The run prints the selected device, vendor and device
IDs, driver, `vertex_count=3`, `timestamp_period_ps`, four `timestamp[i]`
ticks and `capture_bytes=1296000`. The script then checks the capture against
the flat indirect CPU fixture digest
`e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d`.

Results on December 10, 2026 (Linux 5.15, Debian 12, Vulkan loader 1.3.239):

| Run | Device | Driver | Period | Compute pass | Render pass | Pixels | Validation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| hardware | NVIDIA GeForce RTX 4060 Ti, vendor 0x10DE device 0x2805, Vulkan 1.4.357 | NVIDIA 620.73.04 | 1 ns | 2,464 ns | 280,448 ns | match | 0 |
| software | llvmpipe (LLVM 15.0.6, 256 bits), CPU | Mesa 22.3.6 | 1 ns | 93,360,617 ns | 50,733,519 ns | match | 0 |

The software row is a reference for correctness only. Its durations include
lavapipe's first-use shader compilation and are not performance evidence.

## Browser WebGPU

`playground/tests/browser/gpu-timestamps.spec.mjs` loads the indirect example,
replaces its source with this fixture plus the call line, and expects the
output `3 vertices · 720 × 450 · 4 timestamps t0 t1 t2 t3 ns` with
non-decreasing ticks. When the adapter lacks `timestamp-query`, the provider
must refuse with `WebGPU device lacks timestamp-query`; the test checks that
refusal instead and records the adapter in its annotations.

## Range rules

`bootstrap/linux-x64/towerc --test scaffolding/library/graphics/timestamp_range_test.tower --jobs 1 --test-details --foundation scaffolding/foundation.tower`
checks the boundary, resolve-range and ordering rules shared by the explicit
providers.
