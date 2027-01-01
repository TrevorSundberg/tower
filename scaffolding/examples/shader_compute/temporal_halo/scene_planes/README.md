# Two sampled planes in the workgroup image entry

Import the exported stage and return its function value from the [selector](select.tower). The stage returns void. Its first ten u32 arguments are global XYZ, local XYZ, workgroup XYZ and local invocation index. The four pointers that follow are positional. The binding attributes apply to the exported function.

| Parameter in order | Checked type | Declaration attribute | Manifest resource |
| --- | --- | --- | --- |
| First sampled view | `SampledFloat2D*` | `[image_binding(1, 100)]` | `sampled-2d-float,group1,binding100` |
| Second sampled view | `SampledFloat2D*` | `[second_image_binding(1, 164)]` | `sampled-2d-float,group1,binding164` |
| Diagnostic output | `WriteRgba32Float2D*` | `[storage_image_binding(1, 1)]` | `storage-write-2d-rgba32float,group1,binding1` |
| Workgroup storage | `Halo*` | Defined by the tile and barrier declarations | 100 four-channel texels per group |

Each call to `plane_load_zero` resolves the checked parameter used as its first argument. The stage fetches color and raw depth at the same integer coordinates and mip level zero. Its color calculation retains the [single-input stage's](../working/neighborhood.tower) operation order.

```tower
var src: f32_4;
plane_load_zero(source, pixel % width, pixel / width, &src);
var sample_depth: f32_4;
plane_load_zero(depth, pixel % width, pixel / width, &sample_depth);
src.a = sample_depth.r;
```

These two bindings correspond to the effects-disabled scene reads in Draw's ordinary stage `212082d6` at Draw `06ea8951`. Draw's effects path can modify depth before the tile write. This fixture uses three disjoint 2D views with equal, nonzero extent. Keep them live through completion. Dispatch ceil(width/8) × ceil(height/8) workgroups. All lanes populate their tile slot and pass the barrier before out-of-bounds lanes return.

## Active-effect surface depth

The two-plane entry is a control for raw scene depth. Tower `3d06e93f890d6407aaafdfa952f64b669a8667fa` and its checked-in Linux bootstrap emit SPIR-V `631c91a0` and WGSL `4718fab1` for this public selector. To reproduce the first missing resource, keep all three binding attributes, add `optics: SampledFloat2D*` immediately after the `depth` parameter in `neighborhood.tower`, and insert these lines after `src.a = sample_depth.r;`:

```tower
var sample_optics: f32_4;
plane_load_zero(optics, pixel % width, pixel / width, &sample_optics);
src.a += sample_optics.r;
```

Run the two compiler commands in [build.sh](../build.sh) independently with the edited `scene_planes/select.tower`. Each exits 1 with `second_image_binding requires two sampled workgroup image parameters`. The previously emitted module and manifest survive each refusal. Compiling `neighborhood.tower` with `--library --target x86_64-pc-linux-gnu --emit llvm-optimized` produces three distinct image loads.

Rendering task `8fd6198f-860a-43c3-b3c6-77cead603c07` tracks the full compute entry for Draw. Both the 10×10 tile fill and the center pixel need the following reads:

| Input | Browser group/binding | Operation |
| --- | --- | --- |
| Scene color and raw depth | 1/100 and 1/164 | Integer full-resolution loads at LOD 0 |
| Optics | 3/612 | Integer full-resolution RGBA32Float load at LOD 0 |
| Front alpha | 3/644, sampler 3/817 | Normalized pixel-center coordinates, quarter-size RGBA32Float view, linear clamp-to-edge at LOD 0 |

The activity flag gates the optics and front reads. Replacement requires both `(1 - optics.r) * front.a > 0.25` and positive `optics.g`. At equality the raw depth survives. Verification must exercise filtered samples on the actual view, including at its edges. For WebGPU, filtering `rgba32float` requires enabling `float32-filterable`. [WebGPU texture format capabilities](https://www.w3.org/TR/webgpu/#texture-format-caps)

### Native Vulkan inputs

Draw decoded two 41×23×1 TAA dispatches on an RTX 4060 Ti with driver 595.91.07 and checked the stock module's reflection. These are the views bound in that capture. A separate resize capture used 321×181 followed by 960×640. [Draw revision 45c2e0f1](https://github.com/TrevorSundberg/draw/tree/45c2e0f1cbedd3ce3d8d933781cc2850f6927341)

| Input | Set/binding | View format and extent | Read |
| --- | --- | --- | --- |
| Scene color | 1/0 | `B10G11R11_UFLOAT_PACK32`, 321×181, one mip and layer | Combined sampler2D, integer XY fetch at LOD 0, RGB |
| Raw depth | 1/2 | `D32_SFLOAT`, 321×181 | Integer XY fetch at LOD 0 |
| Optics | 3/16 | `RGBA32F`, 321×181 | Integer XY fetch at LOD 0, R transmittance and G distance |
| Front | 3/17 | `RGBA32F`, 81×46 | Combined sampler, normalized coordinates, explicit LOD 0, alpha. Linear min/mag/mip and clamp to edge |

All three read-only `std430` storage buffer descriptors had binding offset zero. Field offsets below are bytes from the start of the indicated block.

| Block | Set/binding | Range (bytes) | Fields consumed |
| --- | --- | ---: | --- |
| Environment | 0/5 | 1,296 | Far plane at 496 (`env[31].x`). Use the stored value when greater than 1, otherwise 80000. |
| NuclearWorld | 0/22 | 42,752 | Effect activity at 496 (`nuclearWorld[31].x`). Any nonzero value enables the effect. |
| Temporal | 0/14 | 176 | Jitter X/Y at 80/84. Screen width/height at 96/100. |
| Frame | Push constants | 128 | Camera right XYZ and aspect at 80/84/88/92. Camera up XYZ and tangent of half the field of view at 96/100/104/108. |

The compact numeric fixture supplies fourteen raw `f32` words in the following order. This order describes the fixture reader.

```text
active, width, height, jitterX, jitterY, rightX, rightY, rightZ, aspect,
upX, upY, upZ, tanHalfFov, environmentFar
```

## Reproduce from Tower main

Use the Linux x86-64 bootstrap build, LLVM 19, SPIRV-Tools and the Vulkan SDK. For device checks, set `CHROMIUM` to a WebGPU-capable Chromium executable, install the repository's Playwright dependency, and select the intended Vulkan ICD using `VK_DRIVER_FILES`. Set `TOWER_SYSROOT` and `TOWER_LLVM_ROOT` when using a non-system SDK.

```bash
set -euo pipefail
out=$(mktemp -d)
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/tower" TOWER_SHADER_RESOURCES="$out/compiler/share/tower"
export SDK="${VULKAN_SDK:-/usr}"
halo=scaffolding/examples/shader_compute/temporal_halo
bash "$halo/scene_planes/check.sh" "$out/check"
bash "$halo/scene_planes/device.sh" "$out/check"
```

For just the two target modules, run `bash "$halo/build.sh" "$out/modules" "$halo/scene_planes/select.tower"`. The [driver arguments](../build.sh) select `--symbol selected --shader-stage compute --shader-asset neighborhood --workgroup-size 8x8x1`. The two targets are `--target wasm32-unknown-unknown --webidl` and `--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"`.

The 13×11 fixture covers four workgroups, including partial right and bottom edges. Its independent [packet oracle](packet.tower) chooses dyadic RGB inputs whose three transformed channels have known exact values. Source and depth have different values in each channel. Two guard layers surround the three views. The border case shifts the imported helper's origin by one pixel and checks the clamped row and column. The Vulkan runner waits for a fence before making the mapped bytes visible. The WebGPU runner waits for queue completion and mapping, then compares every unpadded row. Each receipt covers all five layers (11,440 bytes).

| Input or binding change | Expected change | Completed packet SHA-256 |
| --- | --- | --- |
| Ordinary | Source Y/Co/Cg and depth-view red | `6a0c980430db983cad769ec2f3688acc530cd15237df6337c6ff99de7e18abaa` |
| Color texture only | Output Co | `d180409c1c270ad10c6f7dfcf9e63b62b5df661d709a0a5d7d2646af05919229` |
| Depth texture only | Output alpha | `fc2647cd48d6b7429bf4f0e484cf95ea62a2fb38d9538b72508023f4b88e735b` |
| Exchange sampled views | Transform depth RGB and take alpha from color red | `90147a575f8347ef50beb205a1ff0aeaf4c4caccca13db6d67992302bca5736e` |
| Second binding 173, both inputs renamed | Same pixels as ordinary | `6a0c980430db983cad769ec2f3688acc530cd15237df6337c6ff99de7e18abaa` |
| Border origin | Neighboring and clamped reads from both views | `7bf67f5eadd241c0200da512f01a561b1b8cbbbb0810624139828b9ce04f710f` |

Both targets reproduced these hashes on an RTX 4070 Ti and on SwiftShader. Vulkan reported NVIDIA driver 595.99.02 and SwiftShader driver ID 10, version 20971520. Chromium 159.0.8154.6 reported NVIDIA 0x2782 (Lovelace) and the Google fallback adapter 0xc0de (SwiftShader). Removing the second annotation, repeating its type, or reusing the first or output coordinate exits 1 on each target and preserves its last module and manifest.

## Private float vectors and the host comparison

Both image stages and the native packet runner import the same working-color
function. The packet runner compares its result with the independently derived
dyadic Y/Co/Cg and depth values at every pixel. The width control then reads the
color into two- and three-lane locals and applies whole-vector addition and
scalar multiplication. Its two 11,440-byte packet results are shown below.
[Shared transform](../working/working_color.tower) · [Width control](widths.tower)

| Variant | Operation checked | CPU, Vulkan and WebGPU packet SHA-256 |
| --- | --- | --- |
| `widths` | `OpFAdd` and `OpVectorTimesScalar` at both widths, including aliased outputs | `e3ed144527f7867366ee0dcd297e5a0858eb23231d7db1e1a25bf49da09eedef` |
| `lane_edit` | The second triple store reads the just-written first lane through its aliased input | `622a07a7b9272f5d317b66e738598ca1306770222e0c264e7948fd201d2053f3` |

The `public_widths` variant runs the same packet through the public by-value
`vec_add` and `vec_scale` at widths two and three. The second argument to
the pair addition increments the first pair and returns another pair. The scale
factor reads the incremented lane, so a second evaluation changes the output. Native,
Vulkan and WebGPU all read the saved first argument and reproduce the `widths`
packet. The [by-value width fixture](value_widths.tower) also constructs a
triple from a pair and a scalar, then combines a triple with the saved
depth. The same Tower constructors select the component order for the CPU,
Vulkan and WebGPU paths.

The compute emitter uses the checked parameter, field and local declaration
identities of a direct Tower call. It can pack a straight-line function that
writes every lane in order as `out[i] = left[i] + right[i]` or
`out[i] = input[i] * scalar`. Vector arguments must address complete locals
of the same nominal record type. The scalar in the
scale signature is an f32 value. A cross-lane assignment keeps its individual
loads and stores. An extra unsupported effect, a mixed-width pointer call
or a workgroup tile address passed to a local helper fails compilation.
The original foreign texel operations remain available to older source.

The image library binds the three records through the checked signature of
`tower_shader_float_vectors_v1`. Its third parameter must agree with the
load/store texel. The first two parameters bind `float_vectors.vec(f32, 2)`
and `float_vectors.vec(f32, 3)` for function-local arithmetic. Aliases
of these records produce identical modules and manifests. The `check.sh`
controls substitute separate same-layout records throughout the pair and
triple helpers. Both targets reject them even though their Tower calls
type-check. Older SDK resources supply the four-lane binding through
load/store alone. Short-vector emission with this compiler needs the new
image library signature.

On native x86-64 the two-, three- and four-lane Tower records have alignment
4 and array strides 8, 12 and 16 bytes. SPIR-V uses function-local vectors
in this control. WGSL uses private-to-the-invocation `vec2<f32>`,
`vec3<f32>` and `vec4<f32>` locals. A host-shareable WGSL array of vec3
requires a 16-byte stride. Vulkan std430 also gives vec3 base alignment 16.
The texture and tile interface here exchanges four f32 lanes per texel.
A three-lane buffer interface would require its own explicit stride contract.
[WGSL layout](https://www.w3.org/TR/WGSL/#alignment-and-size) · [Vulkan layout](https://docs.vulkan.org/guide/latest/shader_memory_layout.html)

The source syntax in these fixtures uses individual declared fields and
ordinary functions. Direct infix arithmetic on an entire Tower record and
multi-component swizzle syntax await the shared frontend. The four-lane
image alias accepts `r/g/b/a`. The two shorter generic vectors use
`x/y[/z]`. The older shorter color records have separate nominal identities.

## Linux compiler pin

The [Linux x86-64 development kit](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-scene-planes-d9ac76da-linux-x64.tar.gz) carries the compiler built from `d9ac76da9f6b4edae38d47bc425ac7731a4a7f62`, its installed resources, the compilable selector, modules and both adapters' receipts. [Recover it](../../../../../docs/archived-inputs.md#recover-a-single-file) at its original path. From the repository root in the LLVM 19 and Vulkan SDK environment above, run

```bash
set -euo pipefail
pin=distributions/tower-scene-planes-d9ac76da-linux-x64.tar.gz
echo "af927c8eb70c9232e2b54ff68254a127e96497d89e1bb0cf56f2cffeb31f7d7a  $pin" | sha256sum --strict -c
kit=$(mktemp -d)
tar -xzf "$pin" -C "$kit"
(cd "$kit" && sha256sum --strict --quiet -c SHA256SUMS)
export TOWERC="$kit/towerc" TOWER_SHADER_RESOURCES="$kit/share/tower"
out=$(mktemp -d)
bash "$kit/example/scene_planes/check.sh" "$out"
for variant in ordinary alternate border; do
    for ext in wgsl spv wgsl.manifest spv.manifest spvasm; do
        cmp "$out/$variant/neighborhood.$ext" "$kit/products/$variant/neighborhood.$ext"
    done
done
```

## Installed WebGPU application

Build the guest from the imported `neighborhood` declaration with the Linux
development compiler. From the repository root, with the Chromium and LLVM
prerequisites above, run

```bash
set -euo pipefail
out=$(mktemp -d)
p=$PWD/scaffolding/examples/shader_compute/temporal_halo/scene_planes
bash playground/scripts/build_linux_x64.sh "$out/kit"
export TOWERC="$out/kit/tower"
mkdir "$out/app"
make -C "$out/app" -f "$p/Makefile" sources="$out/kit/share/tower" scene.wasm
bash "$p/check_guest.sh" "$out/check"
```

Serve `scene.wasm`, this directory's `webgpu.mjs`, and the playground's
`graphics-imports.mjs` and `host-bytes.mjs` together. Open one borrowed
session on the caller's device. The guest creates its shader from the
installed package. The browser prepares its pipeline asynchronously.
With a matching set of three nonoverlapping 2D views, record as follows.

```js
const session = await openBorrowedGraphics(device);
try {
  const record = await openScenePlanes(session);
  const views = [colorView, depthView, outputView].map(view => session.borrow(view));
  const encoder = device.createCommandEncoder();
  const pass = encoder.beginComputePass();
  record(pass, ...views, width, height);
  pass.end();
  // Append any readback copies before finishing the encoder.
  device.queue.submit([encoder.finish()]);
  await device.queue.onSubmittedWorkDone();
} finally {
  await session.finish(false);
}
```

The caller retains the device, pass, finish, submit, readback and resource
lifetimes. Discarding the unsubmitted encoder leaves the texture intact.
The Tower recorder binds the actual views at the common group and slots
from the installed declaration. It dispatches the 8×8 tile grid. The
five little-endian u32 header fields are group, first sampled binding,
second sampled binding, storage binding and byte offset of WGSL. The
NUL-terminated SHA-256 hex digest lies between the header and WGSL.
The browser's module import validates the installed digest before use.

The check rebuilds the CPU oracle, verifies its ordinary and swap packets
against the checksummed historical kit, and compares the submitted shader
with current standalone emission. It records the device and actual view
identities at dispatch for stock, remapped depth (164 to 173), last usable
guest after refusal, and restored source. Each replay checks the ordinary,
swapped and discarded 11,440-byte packets and copy-row padding. The
standalone Vulkan/WebGPU comparison remains available through `device.sh`.

The browser provider retains the last native layout and three-view group in
each borrowed session. Another pipeline or group index replaces the layout.
A different binding slot or view in any position replaces the group. Each
record gets a fresh callback-local group handle. A recorded pass keeps its
bindings across replacement and session finish. The caller owns its views
through GPU completion. Serve the matching provider with newly built guests
to supply their private `webgpu_plane_pair_group` import.

To compare the accepted guest, current guest and explicit-layout JS on one
physical adapter, continue from the installed application check above. Use
an idle executor. The browser validates the ordered resources and the full
readback before measuring. The output directory must be new.

```bash
pin=docs/evidence/scene_planes_webgpu_95012e88.tar.gz
echo "65f2ceab7b345652b7733dce80443489e33feb0f8547692e6f495410a968d841  $pin" | sha256sum --strict -c -
mkdir "$out/accepted"
tar -xzf "$pin" -C "$out/accepted"
(cd "$out/accepted" && sha256sum --strict --quiet -c SHA256SUMS)
for phase in ordinary edit restored; do
    slot=164
    if [ "$phase" = edit ]; then slot=173; fi
    node "$p/check_browser.mjs" "$out/check/$phase/scene.wasm" \
      "$out/accepted/inputs/cases" "$out/accepted/$phase/submitted.wgsl" \
      "$out/compare-$phase" "$slot" --compare "$out/accepted/$phase/scene.wasm"
done
```

Each `device.json` contains creation counts, observed group retirement,
packet digests, CPU recording samples and, on adapters with timestamp
queries, elapsed GPU pass times for separately submitted 512-dispatch
batches. The single-record samples are subject to browser clock resolution.

## Recording the native Vulkan scene pass

From a Linux x86-64 checkout, build the development compiler and set the
physical Vulkan ICD, Vulkan SDK and LLVM 19 environment described above.
The ordinary native target compiles the imported neighborhood stage and its
host in the same invocation. The target remains explicit so the default
Make recipe still builds the WebGPU guest.

```bash
set -euo pipefail
out=$(mktemp -d)
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/tower" SDK="${VULKAN_SDK:-/usr}"
# Set VULKAN_LOADER to the absolute libvulkan.so.1 if outside $SDK/lib.
p=$PWD/scaffolding/examples/shader_compute/temporal_halo/scene_planes
mkdir "$out/app"
make -C "$out/app" -f "$p/Makefile" vulkan
bash "$p/check_vulkan.sh" "$out/replay"
(cd "$out/replay/stock/ordinary" && "$out/app/vulkan" && cmp vulkan.bin ../../ordinary.bin)
```

The package starts with four little-endian u32 coordinates for the group,
color, depth and output. Word-aligned SPIR-V occupies the remaining bytes.
The compiler takes all four coordinates from the selected stage. The
application supplies its device and its physical limit on bound sets to
`prepare_scene`. It passes actual disjoint, single-layer RGBA32F views
to `bind_scene_views` by name. Keep each pool, set, pipeline and referenced
view live through the last recorded use. A changed view triple needs a
fresh set. Destroy partial pipeline handles on preparation failure.

Call `record_scene(vk_gpu_compute_pass(primary), &pipeline, set, width, height)`
outside a render pass with the primary already recording. The call binds the
compute pipeline and descriptor set and records ceil(width/8) × ceil(height/8)
× 1 groups. The caller uploads all five layers, transitions the views to
GENERAL, records the dispatch, makes shader writes visible before copying,
ends its primary, submits once and waits for its fence before mapped readback.
The discard control sends the dispatch to a separate primary, ends it and
releases its pool. Only the upload and copy reach the queue in that control.
[Native recorder](vulkan_scene.tower) · [Application](vulkan.tower)

The check rebuilds after editing only the second binding from 164 to 173,
rejects a collision at 100 and compares the retained executable and depfile.
It replays stock, edited, retained and restored applications, comparing all
11,440 bytes for ordinary, swapped and discarded recordings. The first two
digests appear above. Discard returns the complete initial packet with digest
`1a5d3135b5bb2a8321601875979c6b0a421aca604c96bde2404e6fcf0b6d3512`.
