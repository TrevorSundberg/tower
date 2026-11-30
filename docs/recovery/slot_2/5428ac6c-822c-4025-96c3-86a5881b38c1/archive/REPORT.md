### Scale a checked smooth fragment by binary32 one half

Rendering worker `5428ac6c-822c-4025-96c3-86a5881b38c1`, host 2. The acceptance
check was to compile the original smooth fragment and the edited fragment with
the ordinary driver at one and four jobs, validate both graphics profiles,
and compare completed unequal-w Vulkan draws with independent CPU predictions.
The historical flat, constant-w and unequal-w captures had to survive intact.

**Inputs and lowering.** Assigned base `f63d51fe` descends from public
`04ac3d18`. The archive from `53ba9431` matched its 7,132,194-byte receipt,
SHA-256 `c96f7f3c75d71e286a15bf84bfac2ba1c66bec4cf27064854f5c05ca337d57b8`.
All 363 indexed files verified. The rebuilt Tower stream fixture reproduced
the 12-byte signed position stream and 16-byte f32 stream in that packet.
The retained compiler reproduced the three native captures on this device.
The clear oracle and row-copy source matched their public blobs at `3dd5f11f`
(SHA-256 `eafff14f025e76b67a99b7f8e79a72fb89691d10034f496390b5e2fe4e456b66`
and `18284e64a400afa23f2c8427d3cbdb5223a2a2d073e96960e6ee9d85d2ba763b`).
The [Draw/Tower contract](draw_tower_rgba8_v1.md) identifies the reference revisions.

The base driver rejected the scale at the f32 expression guard. Canonical
Foundation already contained a checked input load, binding copies and a multiply
with `bits(f32, 1056964608)`. The synchronous emitter borrows those nodes from
the checked program. Its local bindings retain the loaded input ID. The new
fragment path checks that ID, the resolved operation, and the typed right
operand's exact bits. Constants and instructions go in the existing per-emission
buffers. Stages, worker admission and interpreter operations keep their previous
ownership. The edited example uses a different entry name from the original.

**Result.** Implementation `f55396ed4cf8e3c8f16841c8dba674942514d885` was
rebased onto public `9a185eeb691a238484db060be546605b6a648b76`. The documented
Linux native build used the verified in-tree bootstrap, LLVM 19.1.7 and no
private compiler override. The rebased driver SHA-256 was
`519ecbb1543681c467ac87f324de7715dfb8feaad9472018a4338d36960f20df`.
On both profiles and at both widths the 348-byte original matched the prior
module. The 384-byte edit contains a float constant 0.5 and one OpFMul feeding
red. External SPIRV-Tools 2023.1 validated all eight outputs for Vulkan 1.1.
The [sample instructions](../scaffolding/examples/shader_vertex_color/README.md#halve-the-interpolated-red-in-the-fragment)
give the commands, module hashes, bound layouts and sample results. Four
concurrent jobs-4 processes reproduced the scaled WebGPU-profile module.
Addition, a dynamic factor, 0.25, repeated scale, wrong attribute/pointer types
and compute-stage f32 all failed with exit 1 on both profiles at both widths.
The accepted module and depfile survived all 32 negative invocations.

On NVIDIA GeForce RTX 3060 (discrete, 10de:2504, UUID
4c27900576da6475d3ee6f88f8a0699a, driver 615.71.09), queue family 0,
index 0, the four submissions signaled before coherent mapping. Synchronization
validation counted zero warnings/errors. All three historical capture pairs
matched the retained native files byte for byte. The fourth pair reused the
unequal-w inputs and the update of vertex 1 from ½ to ¾. Every covered pixel's
GBA was 00 00 ff and every clear RGBA was 11 22 33 ff. An independent replay
adapted the input packet's integer edge functions to double the perspective
denominator before rounding. It found 156/160 and 155/160 nearest red codes,
with four and five one code lower. All 3,776 clear pixels matched. Substituting
the original unequal-w capture or changing a single clear byte failed replay.
The rerun after rebase reproduced all modules and captures.

**Numerical boundary.** The shader path is qualified for a smooth nonnegative
finite f32 whose half is normal or +0 in the documented RGBA8 range. The draw
observes a quantized color. It cannot establish NaN payload, subnormal, or
signed-zero behavior of the shader. Graph interpreter, fast interpreter and
linked strict native CPU runs checked subnormal ties (also at comptime),
signed zero, canonical arithmetic NaN and ¾ times ½. Optimized native IR calls
`tower_strict_float_binary` for the same Tower function. Browser rendering of
the scaled module belongs to the separately assigned device check.

**Measurements.** Ryzen 5 3600, 6 cores / 12 threads, Linux x86-64, warm files.
One warm-up then three fresh processes per case, GNU time. Compiler jobs 1
used CPU 0 and jobs 4 used CPUs 0–3. The table gives median wall seconds,
median user+system seconds and maximum RSS KiB. All measured modules and
captures were checked. The three-pair original framebuffer used the retained
compiler for its host executable. All framebuffer processes used CPUs 0–3,
one graphics queue and the same device. Times include setup and destruction.

| Case | Wall s | CPU s | Peak KiB |
| --- | ---: | ---: | ---: |
| Base driver, original fragment, jobs 1 / 4 | 0.21 / 0.24 | 0.21 / 0.24 | 72020 / 77472 |
| Updated driver, original fragment, jobs 1 / 4 | 0.21 / 0.25 | 0.21 / 0.26 | 72644 / 78056 |
| Updated driver, scaled fragment, jobs 1 / 4 | 0.21 / 0.24 | 0.21 / 0.26 | 72508 / 77596 |
| Original framebuffer, three historical pairs | 0.23 | 0.22 | 117808 |
| Updated framebuffer, three historical pairs | 0.24 | 0.23 | 117976 |
| Updated framebuffer, all four pairs | 0.24 | 0.24 | 117116 |

The short compilations showed no four-worker speedup. GPU timestamps,
per-allocation compiler accounting and worker idle time were unmeasured.

**Instrumentation and iteration.** CMake address and thread builds instrumented
`compute_expression`. Both compiler link maps identify runtime-allocate.o and
tower_work_host.o in libtower-compiler-memory.a. Both instrumented compilers
reproduced both modules at jobs 1 and 4. Their independent CPU replays passed.
Device address checks passed with leak detection disabled. Unfiltered device
LSan reported 11,685 bytes / 27 allocations for three pairs and 15,580 / 36 for
four. This matches the per-pair retention in the earlier validation-layer
experiment. Device TSan again faulted reading 0x1048. These device checks
remain open, as does source-level UBSan. Each of the framebuffer object,
selected runtime object and private Vulkan loader independently triggered one
relink via the executable depfile. The next executable and object queries
were clean.

A direct emitter-unit compile first omitted the source Foundation resource
root. Providing it made the unit compile. A trial harness used unsupported
`else if` syntax and failed before creating a device. Nested blocks fixed it.
A strict CPU probe's exported main collided with the driver's entry. Using
ordinary top-level execution and a u32 trap code exercised all three CPU paths.
Worker evidence includes the diagnostics, exact streams, SPIR-V, readbacks,
compiler package, raw timings, sanitizer logs/maps and a Git bundle for manager
review. Publication, hosted verification and Jenkins are manager-owned.

#### Receiver checks

In a Tower checkout with the prerequisite printed in source-bundle.log:

```sh
(cd "$PACKET" && sha256sum -c MANIFEST.sha256)
git bundle verify "$PACKET/source.bundle"
git fetch "$PACKET/source.bundle" refs/heads/rendering/checked-smooth-fragment-scale
git log -2 --oneline FETCH_HEAD
```

The compiler package in compiler/ runs on Linux x86-64 with LLVM 19 and
SPIRV-Tools on PATH. Run matrix.sh OUTPUT from the source root with
TOWERC set to the extracted compiler/towerc. Use the checked-in sample's
check OUTPUT --scaled with a hardware ICD and the Khronos layer. Compare
the resulting four .rgba files with device/. The case labeled base in
base/times is the historical fragment with the unmodified driver. In the
times files sample 0 is the warm-up. device-times uses separate processes
for all samples. The strict control is strict/profile.tower, run with
--foundation "$PWD/scaffolding/foundation.tower" in both interpreter modes
and as a linked guest program. The link maps identify the allocator and
transport used by the instrumented compiler and harness.

The source bundle contains the implementation and journal, based on
9a185eeb691a238484db060be546605b6a648b76. Manager acceptance/publication
and scaled browser execution are outstanding.
