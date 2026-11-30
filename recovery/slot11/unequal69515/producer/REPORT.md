### Perspective interpolation on a WebGPU canvas

Rendering assignment `53ba9431-d500-49c8-9788-6f22eb516f01`, host 2.
The acceptance check uses the four separated pixel centers selected before
the Vulkan run in `f61b8701`. Both browser frames must match their rational
perspective predictions there, distinguish the affine controls, preserve
clear RGBA and covered GBA, and appear on the browser surface. All 108
indexed inputs verified in archive
`65cf646730fd1e87953085bbf12fd2672164670385b3cdc8fc260d669cf8492a`.
The checked shaders at `778169f38d5ed7ad657f876176e48334ef8300c7` also
match their sources on assigned base `ab45231b`.

**Driver.** The incoming Linux compiler (`1d688955f5974508`) refused
both WebGPU stages with “smooth f32 requires a Vulkan graphics stage”.
The shared emitter already lowers the vertex input, output, and fragment
load. Implementation `e21eb19610cf1d3efd109e24bff557c8d814e0bb` admits
the existing smooth interface on either graphics profile. Compute still
fails at the stage check. With LLVM 19.1.7 and SPIRV-Tools 2023.1, jobs
1 and 4 produced these validated WebGPU binaries. Each equals the
corresponding native-profile input at both widths.

| Module | Bytes | SHA-256 |
| --- | ---: | --- |
| Perspective vertex | 880 | `fc6e7255aec78c1d23dd93e13ae3cacd6e9cb5eac28a314650df3fee690f8ad7` |
| Smooth fragment | 348 | `42b2c8e137924f509b020c2133fcd9133a2542c00d205c6ad6179aee269f4094` |

At each width the signed flat attribute, wrong smooth attribute, wrong
fragment pointer and smooth arithmetic controls returned 1, reported
their entry and source location, and preserved the accepted module and
depfile. The smooth compute control returned 1 with the graphics-stage
diagnostic. Five shader_indirect WebGPU entries and the flat bound pair
matched the reviewed compiler. Four simultaneous jobs-4 compiler processes
also reproduced each smooth stage.

**Browser.** Offline naga-wasi-cli 0.1.0 translated both stages. The trace
ties the WGSL to the pipeline bound at both draws. Location 0 is
`sint16x2` for (w,y), location 1 is scalar `float32`, both stride four.
The vertex wrapper negates clip y. Downward WebGPU framebuffer y then
places the three corners at the same top-left coordinates as the positive
Vulkan viewport. One command buffer uploaded 12 bytes per stream, drew
three vertices, saved the image, copied ¾ from upload offset 12 to vertex
offset four, and drew three more. The two texture-to-buffer copies used
pitch 256 and offsets 0/8192. Queue completion preceded mapping.

Chrome for Testing 159.0.8154.6, X11 on Xvfb, selected the discrete NVIDIA
GeForce RTX 3060 (10de:2504), Vulkan 1.4.351, driver 615.71.09.
The configured canvas and pipeline target both used `rgba8unorm`.
Chromium reported GPU compositing enabled, ANGLE Vulkan and GaneshVulkan
on NVIDIA. At DPR 1 the canvas began at browser (32,88) and desktop
(32,201). Both 64×32 crops from each Chromium and independent X11
screenshot matched the mapped frame byte for byte. The packet retains
all four PNGs, crop geometry, raw bytes, GPU report, WGSL, commands,
completions and the rejected unsigned position format.

| Pixel center (pixel index) | Original perspective / affine / WebGPU | Edited perspective / affine / WebGPU |
| --- | --- | --- |
| (13,6) | 29 / 52 / 29 | 39 / 74 / 39 |
| (17,7) | 60 / 87 / 60 | 81 / 125 / 81 |
| (10,11) | 34 / 44 / 34 | 38 / 54 / 38 |
| (13,13) | 58 / 74 / 58 | 68 / 96 / 68 |

The integer replay checked all 3,776 clear pixels and all 960 covered
GBA bytes. Original had 154/160 nearest perspective reds. At (12,6),
(17,8), (8,10), (8,14), (13,15), (8,18) the codes were one lower.
Edited had 156/160 nearest, with one lower at (19,8), (16,10), (15,13),
(11,14). None of the 320 covered reds matched rounded affine.

**Native comparison.** The registered Vulkan executable ran separately
on device UUID `4c27900576da6475d3ee6f88f8a0699a`, family 0.
Its three fence waits signaled with zero validation warnings/errors.
Flat, constant-w and unequal-w captures each matched the retained input.
The unequal-w pair from both APIs has SHA-256
`976b5fecd78ba058b23f521fdda8d7753d147911da14e811bad1775a5b452454`.
The existing flat WebGPU sample passed both frames in the mapped,
browser and desktop images, the incomplete-swap and unsigned-format
controls, and both mobile browser scales (2.625 and 1.375).

**Measurements.** Linux x86-64, Ryzen 5 3600, 6 cores / 12 threads,
warm files, one warm-up then three measured fresh processes, GNU time.
Each value is median wall seconds / median user+system seconds / maximum
RSS in KiB. Jobs 1 used CPU 0 and jobs 4 used CPUs 0–3. The reviewed
compiler's flat vertex took 0.21/0.21/72124 and 0.24/0.25/77688.
The rebuilt compiler took 0.21/0.21/71840 and 0.25/0.26/79236.
The perspective vertex took 0.21/0.21/72628 and 0.26/0.27/77608,
the fragment 0.21/0.21/72724 and 0.24/0.25/79600. The packet records
the old compiler's refusals separately. No speedup was observed on
these small shaders.

After pixel qualification, the complete flat browser check on CPUs 0–3
took 3.55/2.89/269624 with the original page and 3.67/2.97/269276
with the updated page. The wall samples spanned 3.53–3.61 and 3.49–3.70 s
respectively. The perspective check with both visible captures took
1.75/1.60/208332. These include browser startup, image capture and
shutdown. GPU timestamps, allocator counts and worker idle times were
unmeasured.

**Validation and limits.** A direct CMake configure omitted the bootstrap
and a subsequent direct link omitted the backend provider. The established
`bash playground/scripts/build-native.sh` with a fresh cache verified the
checked-in bootstrap and built the complete CLI. A direct driver attempt
to link the exported Tower checker as a guest executable reported duplicate
`main`. The documented build links its library object with the selected
host-library runtime. A separate host link depfile listed the fixture
object and runtime object. Touching each independently triggered one relink,
followed by a clean executable and object query.

Native CMake address and thread builds instrumented `tower.fn.word_shader`.
Both link maps selected `libtower-compiler-memory.a(runtime-allocate.o)`
and `tower_work_host.o`. Both compilers produced the accepted modules at
widths 1 and 4 with clean sanitizer logs. Instrumented fixture and CPU
replay processes also passed. Source-level UBSan, shader instrumentation,
physical scanout and other adapter/browser combinations remain unverified.

The branch started at `ab45231b` and rebased onto public main `9a09968f`,
whose intervening changes concern native macOS display checks. The
documented clean build and complete perspective readback/capture comparison
passed on the rebased source. The flat browser suite passed again.
Publication, hosted verification and Jenkins belong to the rendering manager.
[Reproduction commands](../scaffolding/examples/shader_vertex_color/webgpu/README.md#reproduce-the-perspective-check)

**Packet replay.** From this directory on Linux x64, run the following in Bash.

```sh
set -eu
sha256sum --strict --quiet -c MANIFEST.sha256
git -C "$TOWER_CHECKOUT" bundle verify "$PWD/source.bundle"
./replay browser-perspective/full/readback.rgba unequal
cmp browser-perspective/full/readback.rgba input/native-perspective.rgba
cmp native-device/perspective.rgba reconciled/full/readback.rgba
cat browser-perspective/full/{original,edited}.canvas.rgba | cmp - native-device/perspective.rgba
cat browser-perspective/full/{original,edited}.desktop.rgba | cmp - native-device/perspective.rgba
```

The bundle ref is refs/heads/rendering/webgpu-perspective, based on public
9a09968f. revisions.txt lists both commits. prepare.sh and check.sh contain
the tested README commands. input/ contains the incoming receipt, member
hashes, native capture and Tower replay. compiler/ contains the clean-built
ordinary driver and resources, indexed by compiler.sha256. jobs-1/ and
jobs-4/ are current WebGPU outputs. browser-perspective/full/ retains mapped
bytes in the observed format, RGBA crops, full PNGs, geometry and API trace.
browser-perspective/gpu.json records the compositor. browser-flat/ contains
the flat controls, and native-device/ the independently rerun Vulkan fixture.
reconciled/ is the repeat on the rebased implementation. Match the host paths
in host-environment.sh to your installed libraries, SPIRV-Tools, authenticated
display and headed Chromium. The opaque cookie is outside the evidence.
