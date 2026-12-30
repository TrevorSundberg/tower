# Tower GPU commands

Application code imports `library.graphics.gpu`. The application build selects
one provider. Its entry module imports both the application and that provider,
so the compiler can see their bodies together. Selection belongs to the build:
a Windows program can select Vulkan even when D3D12 is also installed.

The first shared operations record a draw, one indirect draw, a compute
dispatch or an indirect compute dispatch. Passes have distinct types. The
caller borrows a pass after setting up its pipeline and bindings. An indirect
draw consumes one four-word `DrawArguments` at a byte offset. An indirect
compute dispatch consumes one three-word `DispatchArguments` record at a byte
offset. A compute dispatch counts workgroups.
Resource ownership, transitions and queue completion stay with the caller
that owns the recording scope. The command layer does not allocate an
encoder, inspect GPU data or submit a second command buffer.

The shared texture contract currently covers a single-layer, single-mip 2D
`GpuTexture` with `GpuTextureRgba8Unorm`. `gpu_texture` records the requested
usage bits and retains the image through submission completion. The
`gpu_copy_buffer_to_texture` and `gpu_copy_texture_to_buffer` operations take
explicit byte offsets and `bytes_per_row`, copy only the requested active
rectangle, and require copy-compatible buffer and texture usage. WebGPU keeps
the API's pitch and offsets in its `GPUImageDataLayout`. Vulkan transitions the
image between transfer layouts and retains it until the fence and mapped
readback complete. The contract fixture uses a 2×2 image, 256-byte rows and
non-zero source and destination offsets with guard bytes.

| Provider | Texture contract evidence |
| --- | --- |
| Vulkan | Hardware RTX 4060 Ti run with validation, fence completion, active-pixel and guard-byte checks. |
| WebGPU browser | Hardware RTX 4060 Ti run in Chromium with adapter identity, queue completion and readback checks. |
| D3D12 | Common texture-shape fixture compiles for `x86_64-pc-windows-msvc`; no Windows device is available on this host. |
| Metal | Common texture-shape fixture compiles for `aarch64-apple-darwin`; no Apple device is available on this host. |

| Provider | Recording call | Native interop |
| --- | --- | --- |
| Vulkan | `vkCmdDraw`, `vkCmdDrawIndirect`, `vkCmdDispatch`, `vkCmdDispatchIndirect` | Borrow the recording command buffer and indirect buffer using the typed helpers in [gpu_commands.tower](vulkan/gpu_commands.tower). Native commands can continue on the same command buffer. |
| WebGPU C ABI | `wgpuRenderPassEncoderDraw`, `wgpuRenderPassEncoderDrawIndirect`, `wgpuComputePassEncoderDispatchWorkgroups`, `wgpuComputePassEncoderDispatchWorkgroupsIndirect` | Borrow the render-pass encoder, compute-pass encoder and buffer already owned by the host. The [raw imports](webgpu/raw_commands.tower) use the [webgpu.h declarations](https://github.com/webgpu-native/webgpu-headers/blob/a1dc77409bb2b8bd80540cbf4b8db219e123e909/webgpu.h). |
| D3D12 (Windows x64) | `DrawInstanced`, `ExecuteIndirect`, `Dispatch` and a dispatch command signature | The [COM provider](d3d12/gpu_commands.tower) borrows the command list, resource and device-owned DRAW or DISPATCH command signature. |
| Metal (Apple arm64) | Direct and indirect `drawPrimitives`, `dispatchThreadgroups` | The [Objective-C provider](metal/gpu_commands_arm64.tower) borrows the corresponding encoder and uses cached selectors, the selected primitive topology and the bound kernel’s local size. |

For Vulkan-specific commands inside a shared pass, import the Vulkan provider
in that target's module and borrow the existing command buffer:

```tower
fn set_native_scissor(pass: GpuRenderPass*, rect: VkRect2D*) {
    vkCmdSetScissor(vk_render_command_buffer(pass), 0, 1, rect);
}
```

The WebGPU C ABI has corresponding encoder and buffer accessors. D3D12
exposes the original command list and resource, and Metal exposes the original
render or compute encoder and buffer. Each accessor requires its provider's
pass. A borrowed handle stays valid for the owner's recording interval.
Import the file that declares a raw operation. For example, native
`wgpuDeviceCreateRenderPipeline` is in `library.graphics.webgpu.raw_device`,
and `vkCmdDraw` is in `library.graphics.vulkan.counted_abi`. The Playground
bundles the shared application interface and supplies its canvas provider.
The [native WebGPU device declarations](webgpu/raw_device.tower) cover buffer
and shader creation, render/compute pipelines, binding groups, command
encoders, queue submission and release. The [WGSL shader helper](webgpu/shader_module.tower)
passes the source and label lengths to the native device without copying them.
The browser WebIDL provider has a different ABI.

The [vertex-color window](../../examples/shader_vertex_color/window_scene.tower)
records its draw this way. The [generated-draw window](../../examples/vulkan_generated_draw/window_draw.tower)
uses all three operations, with its Vulkan memory barrier between dispatch and
indirect consumption.

Compile the [same caller](../../tests/gpu_recording/commands.tower) for each
provider. From the repository root:

```sh
bootstrap/linux-x64/towerc scaffolding/tests/gpu_recording/vulkan.tower \
  --library --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower \
  --target x86_64-unknown-linux-gnu --emit llvm-optimized -o /tmp/vulkan-commands.ll
```

Use `webgpu.tower` to inspect the WebGPU C ABI. In the optimized output, look
inside `record_workgroups` and `record_draws` for the selected native calls.
These fixtures compile without a GPU. Device execution is a separate test.

## Using the same application in Draw and the Playground

The application selects its shaders, describes pipelines and buffer ranges,
and orders copies, compute dispatches, barriers and draws in Tower. The
[indirect example](../../examples/playground_indirect/main.tower) shows a
compute pass writing the vertex count consumed by the following draw. The
[perspective example](../../examples/shader_vertex_color/webgpu/perspective/main.tower)
binds two vertex streams and the vertex and fragment stages explicitly.
A native-only operation belongs in the selected provider or in a
backend-specific Tower module borrowing that provider's active encoder.

The Playground compiles a root importing the browser provider and the project
entry, in that order. The entry retains its project path and source offsets.
For a draw, the shared `gpu_draw` calls the typed `webgpu_render_draw` extern.
The compiled Wasm import resolves the pass handle and invokes
`pass.draw(vertices, instances, firstVertex, firstInstance)` in the same
worker. Graph and Fast install those same bindings on their execution handle.
A browser-specific Tower call can borrow `browser_native_encoder(frame)`
for a raw copy in the active command stream. [Browser provider](providers/webgpu_browser.tower)

The worker requests the device and prepares the project's WGSL modules.
Tower selects the resources, pass descriptors and pipeline entries, encodes
copies and finishes and submits the encoder. WebIDL imports convert handles,
strings and descriptor fields. After submission the worker checks device
errors and readbacks and transfers the completed bitmap to the editor. A
cancelled request releases the bitmap and the window discards its result.
[WebGPU render commands](https://www.w3.org/TR/webgpu/#render-commands)

`gpu_create_compute_pipeline` accepts a `GpuShaderStage`.
`gpu_create_render_pipeline` accepts a `GpuRenderPipelineDescriptor` with
two such stages, topology and optional vertex streams. Each stage names a
module and its entry independently. The helpers call the provider's existing
pipeline functions. The stream array is borrowed during creation.

The shared indirect and bound-color projects select the `draw` module
and named entries. The indirect compute entry uses group 0 binding 0.
Its uniform fragment entry uses group 0 binding 1. The perspective project
selects the separate `vertex` and `fragment` modules. The browser resolves
each selected module to the project's editable WGSL file. The single-stage
projects qualified at `f6c22161` pair individual modules with entry `main`,
including a fragment uniform at binding 0. Keep those project files and
their pipeline descriptions together when testing a native loader migration.

To borrow the WebGPU render-pass encoder, open **Compute and indirect draw**
and replace `main.tower` with the scissor example. Changing the width from
16 to 32 makes pixel (24,8) orange. Both the raw scissor call and the
portable draw operate on the pass returned by `gpu_begin_render`.
[Scissor example](../../examples/playground_webgpu/scissor.tower)

## Indexed drawing

Create the index buffer with `GpuIndex`. A buffer filled by `gpu_copy_buffer`
also needs `GpuCopyDestination`. In a render pass, `gpu_set_index_buffer`
selects the buffer, its unsigned 16-bit or 32-bit index format, and a byte
offset aligned to the index width. Keep the binding and draw in the same pass.

`gpu_draw_indexed` starts at `first_index` elements from the binding offset.
Each index plus the signed `base_vertex` selects a vertex. The requested
index range must fit the bound buffer. `gpu_draw_indexed_indirect` obtains
the same arguments from one 20-byte `IndexedIndirectArguments` record in a
`GpuIndirect` buffer at a four-byte-aligned offset. Use zero for
`first_instance` on devices without indirect first-instance support.

The shared fixture draws the same six vertices using a 16-bit direct binding
and a 32-bit indirect binding. Both start at nonzero binding and index
offsets. The indirect path selects the second command and reads both records
back after the draw. Each resulting frame is compared with the bound-color
reference. [Indexed draw fixture](../../tests/gpu_indexed/indexed_colors.tower)

## Compute-indirect dispatch

`DispatchArguments` contains three little-endian `u32` workgroup counts and
occupies 12 bytes. `gpu_dispatch_indirect` requires a `GpuIndirect` buffer and
a four-byte-aligned offset whose complete record fits in that buffer. A
compute producer must call `gpu_compute_to_indirect` before consuming its
record. Vulkan and D3D12 record an explicit visibility transition or barrier,
while WebGPU orders the storage write and indirect read at the pass boundary.

D3D12 creates a per-frame `DISPATCH` command signature with a 12-byte stride.
WebGPU forwards the same buffer and byte offset to
`dispatchWorkgroupsIndirect`; Metal uses
`dispatchThreadgroupsWithIndirectBuffer:indirectBufferOffset:threadsPerThreadgroup:`.
The shared recording fixtures check the native call and the host contracts
check alignment, range and command-signature arguments. The browser contract
checks that a resident buffer handle and its nonzero record offset reach the
WebGPU encoder unchanged.

## GPU timestamps

`gpu_timestamps(frame, count)` creates a frame-owned set of `count` 64-bit
timestamps. `gpu_time_next_pass(frame, set, begin, end)` arms the next render
or compute pass begun on that frame: the pass start writes index `begin` and
the pass end writes index `end`. `GpuTimestampNone` leaves one boundary
unrecorded, the two indices differ, and each index is written at most once per
frame. An armed frame must begin a pass before it submits or presents.
`gpu_resolve_timestamps(frame, set, first, count, destination, offset)` copies
the written ticks into a buffer created with `GpuTimestampResolve` at an offset
that is a multiple of `GpuTimestampResolveAlignment`, eight little-endian bytes
each, ordered after the passes that wrote them. Resolving an index that no pass
wrote is a contract violation. `gpu_timestamp_period(frame)` returns the
nanoseconds per tick. For readback, copy the resolved range into a
`GpuCopyDestination | GpuMapRead` buffer and register
`gpu_report_timestamps(frame, readback, offset, count)`. After completion the
host reports every tick and the period and fails the frame when a later
timestamp precedes an earlier one. The shared rules live in
[timestamp_range.tower](timestamp_range.tower).

| Provider | Set and writes | Resolve and period |
| --- | --- | --- |
| Vulkan | `VK_QUERY_TYPE_TIMESTAMP` pool reset on the device at creation. Begin writes `vkCmdWriteTimestamp` at top of pipe before the pass and end writes at bottom of pipe after it. Requires `timestampComputeAndGraphics`. | `vkCmdCopyQueryPoolResults` with 64-bit results and wait, followed by a transfer and host barrier. `VkPhysicalDeviceLimits.timestampPeriod`. |
| Browser WebGPU | `createQuerySet({type:'timestamp'})` with the `timestamp-query` device feature, or a refusal naming the missing feature. The arming becomes the pass descriptor's `timestampWrites`. | `resolveQuerySet` into a `QUERY_RESOLVE` buffer. Ticks are nanoseconds, so the period is one. |
| D3D12 (Windows x64) | `CreateQueryHeap` of type TIMESTAMP per set. Begin and end record `EndQuery` around the pass's commands. | `ResolveQueryData` into a buffer in the copy destination state; `GetTimestampFrequency` supplies the period. |
| Metal (Apple arm64) | `newCounterSampleBufferWithDescriptor:` on the device's `timestamp` counter set, requiring stage boundary sampling. The pass descriptor's first sample buffer attachment samples the armed boundaries. | A blit `resolveCounters:inRange:destinationBuffer:destinationOffset:`; the period comes from `sampleTimestamps:gpuTimestamp:` at the first set and at the query. |

The [timed indirect fixture](../../tests/gpu_timestamps/timed_indirect.tower)
times the shared indirect example's compute and render passes, resolves four
ticks, copies them into a readback buffer and reports them together with
the vertex count and pixel capture. The [headless Make target](../../examples/native_gpu_indirect/Makefile)
runs it headless on each requested Vulkan ICD with the Khronos validation and
synchronization layers and compares the capture with the CPU fixture. The
[browser test](../../../playground/tests/browser/graphics-projects.spec.mjs) runs
the identical source in the Playground and checks the reported ticks. On
December 10, 2026 the RTX 4060 Ti (driver 620.73.04) and lavapipe (Mesa
22.3.6) both passed with zero validation messages, and Chromium's WebGPU
adapter on the same GPU reported ordered nanosecond ticks; see the
[test notes](../../tests/gpu_timestamps/README.md). The D3D12 provider's
[vtable double test](d3d12/frame_commands_test.tower) checks the query heap,
`EndQuery` sequence, `ResolveQueryData` arguments and the period, and the
Metal [arming test](metal/frame_encoding_test.tower) checks the boundary
bookkeeping. Neither Windows nor macOS device execution of timestamps has run
yet; the Windows tooling and Metal handoffs compile both providers.

## Remaining backend work

The three editable Playground projects import `library.graphics.gpu`. Tower
selects vertex formats, shader assets and entry points, pipeline topology,
buffer usages and ranges, copies, passes and draw/dispatch counts. Resources
in this frame API belong to the frame through completion. The indirect sample
binds a four-byte range for compute, orders it before the indirect draw, copies
the result into a map-readable buffer and supplies its expected guard bytes.
The browser resolves a logical shader asset to the project's WGSL file. The
execution worker resolves those imports on its device, copies borrowed upload
bytes during each call and retains readback expectations until completion. Legacy projects with their
own declarations of the former scene-specific imports can migrate by copying
the equivalent calls from the current examples.

The Linux x64 Vulkan frame provider runs all three Playground scripts on the
SDL swapchain. The native manifest resolves the selected shader entries and
vertex layouts. The provider binds the guest's buffers, retains descriptor
sets through fence completion and reads back the acquired surface. The RTX
3070 check covers both indirect color paths, swapped vertex colors and the
edited perspective value. [Build and hardware check](../../examples/native_gpu_indirect/README.md)

The Windows x64 D3D12 frame provider runs the same indirect application
offscreen. The Windows WARP and Wine/vkd3d-proton runs on an RTX 4060 Ti
matched the completed vertex count, guards and full image. [Windows WARP run](https://github.com/TrevorSundberg/tower/actions/runs/46581085202) · [Build and run instructions](d3d12/README.md#run-the-shared-indirect-frame)

The arm64 Metal provider creates native resources and pipelines, loads compiled libraries,
encodes the draw and compute work, submits it and checks readback. The Cocoa
window links all three unchanged example programs and captures the acquired
Metal drawable. Cross-build and CPU reference checks passed. Native pixels
are checked by the macOS workflow. [Metal provider](metal/README.md) · [Cocoa window](../../examples/native_metal/README.md)

Windows x64 recording uses the native COM vtable defined in DirectX-Headers
61c77189. The recording test supplies its own vtable and checks all arguments.
Apple arm64 recording uses the Metal selectors defined by metal-cpp 8cdde68a.
The optimized Darwin calls pass two 24-byte MTLSize values by reference to
caller-owned copies, matching Clang for arm64. Intel macOS requires stack
arguments for this call and needs a separate implementation.
The native driver resolves disjoint provider declarations before linking and
diagnoses unsupported combinations. An application can import the raw API
for its selected backend and borrow the same
resources when it uses a platform-specific operation.

The [D3D12 device declarations](d3d12/raw_device.tower) expose
`D3D12CreateDevice`, command queue creation, root signatures and native
compute and graphics pipeline descriptors. Supply DXIL bytes and a root
signature when creating pipelines. The wrapper preserves the signed HRESULT
and the caller's COM output pointer. Link against d3d12.lib on Windows x64.
The [Windows x64 qualification](d3d12/README.md) covers resource creation,
borrowed pipeline binding, buffer copies and barriers, fence retirement and the
native clear and generated-draw reproducer.

The [Metal device declarations](metal/raw_device.tower) cover selecting the
system device, loading a Metal library from dispatch data, finding functions, setting the vertex
and fragment functions, creating render/compute pipeline states and uploading
initial buffer bytes. Supply the dispatch data, Cocoa strings, descriptors and
error pointers. The caller owns references returned by `new` methods.

## Shader assets for a selected target

Tower is the authoring language for new shaders. An application requests a
logical module and entry from its selected graphics provider. For packaging,
the target includes the application triple **and** the graphics API. For
example, `x86_64-pc-windows-msvc` can use Vulkan or D3D12. The same CPU
triple and the same Tower source can require two different shader artifacts.
The compiler host can differ from both deployment targets.

| Deployment target and API | Artifact the package should carry | Current implementation |
| --- | --- | --- |
| Browser Wasm with WebIDL and WebGPU | Compiler-generated WGSL for `createShaderModule` | Full playground builds package WGSL from the checked Tower stages. Both workers verify the selected output against the release receipt or regenerate it from the editable sources. |
| Linux, Windows or macOS with Vulkan | SPIR-V validated for the selected Vulkan environment | The native driver emits Vulkan 1.1 SPIR-V. The deployment device must support the selected features and resource layout. |
| Windows with D3D12 | Compiled shader bytecode for the selected shader model | The Windows sample uses FXC SM5 `.cso` assets. The compute packager uses DXC and DXV for `cs_6_0` DXIL. |
| Apple platforms with Metal | A Metal library compiled for the selected Apple SDK and deployment target | The arm64 macOS package contains checksummed SDK-compiled libraries. The compute and draw checks passed on Apple Paravirtual. Window presentation timestamps were zero for Tower and the SDK control. [Native Mac run](https://github.com/TrevorSundberg/tower/actions/runs/46668737532) |

The Linux host driver's `--emit shader` path packages checked compute entries
and matched perspective vertex/fragment stages. Each manifest records the
application triple, selected provider, device profile, stage layout and SHA-256. The browser and native example applications
verify the installed manifest and device bytes before opening a device.
The example also builds separate Vulkan and DXIL files for the same Windows
triple. On macOS the native Metal sample uses its own SDK packaging step. The common Linux-hosted command rejects Metal. [CLI, project build and load commands](../../examples/shader_package/README.md)

The same checked Tower `fn(u32): u32` can run as an 8×8 workgroup. Pass
`--workgroup-size 8x8x1` for raw Vulkan SPIR-V, or set
`stages[].workgroupSize` to `[8,8,1]` in a version 2 WebGPU stage manifest.
Dispatch counts are in workgroups. A 3×2 dispatch covers 24 columns and
16 rows, so the application binds at least 384 words. The row width comes
from the actual X workgroup count. The default is 1×1×1. The
application-triple `--emit shader` installer accepts both shapes for Vulkan
and WebIDL WebGPU. The installed manifest pins the selected dimensions. [Tower example and reproduction commands](../../examples/shader_compute/grid/README.md)

## Selecting a recording provider

Use the provider-aware native compiler with the checked catalog. The
application imports `library.graphics.gpu` for the declarations it uses.
Its build entry imports `selected_provider` to bring the winning provider
into the same compilation unit. The recording fixture uses this entry.

```sh
towerc scaffolding/tests/gpu_recording/selected.tower --library \
  --foundation scaffolding/foundation.tower --target x86_64-pc-linux-gnu \
  --providers scaffolding/library/graphics/providers/catalog.tower --api vulkan \
  --emit llvm-optimized -o vulkan.ll
```

The catalog offers Vulkan and native WebGPU on its three desktop platforms,
D3D12 on Windows x64 and Metal on Apple arm64. Select `webgpu_native` for
the webgpu.h C ABI. For the Playground command bridge, pass
`--target wasm32-unknown-unknown --webidl`. Its sole applicable provider
is `webgpu_browser`. A native library or browser host must implement the
resulting externs. Provider selection establishes the call ABI at compile
time. Device creation and on-device checks remain the backend owner's
responsibility. See the [target provider catalog contract](../../../docs/attributes.md#target-provider-catalogs).

## Sprites

| Module | What it does |
| --- | --- |
| [sprite_list.tower](sprite_list.tower) | The sprites of a frame as 48-byte records in drawing order, grouped into draws by view and texture page |
| [sprite_pages.tower](sprite_pages.tower) | Images packed into a few large textures. Without a device the pages stay in memory |
| [sprite_shader.tower](sprite_shader.tower) | The entries `sprite_vertex` and `sprite_pixel`: one instance for each sprite, nearest texel times color |
| [sprite_painter.tower](sprite_painter.tower) | Draws a list with `gpu_device`, into one or several targets, with up to four blends |
| [sprite_raster.tower](sprite_raster.tower) | Draws a list into an `Image` without a GPU |
| [line_shader.tower](line_shader.tower) | Colored lines from a storage buffer, for debugging |

[sprite_conformance.tower](../../tests/sprite_conformance.tower) draws with the backend of the
target and compares every pixel with the expected ones. It reads the compiled entries of
`sprite_shader.tower` from the folder `shaders` beside it.
[sprite_times.tower](../../tools/sprite_times.tower) measures how long lists of sprites take.

## 3D scenes

Plain math without a graphics API. Coordinates are right-handed with +Y up, and a camera looks
along -Z.

| Module | What it does |
| --- | --- |
| [matrix4.tower](matrix4.tower) | Matrices as four columns, with views and projections |
| [camera.tower](camera.tower) | A camera with a perspective or orthographic lens, its matrices and its rays |
| [camera_controls.tower](camera_controls.tower) | Flying, walking and orbiting: the pose and the input of a frame give the next pose |
| [frustum.tower](frustum.tower) | Whether a view can see a point, a sphere or a box |
| [mesh_shapes.tower](mesh_shapes.tower) | Plane, box, sphere, cylinder, cone and torus, written into the caller's memory |
| [color.tower](color.tower) | Linear colors, and the exact sRGB curves |

Next to this folder are [vector_math](../vector_math.tower), [quaternion](../quaternion.tower),
[transform](../transform.tower), [bounds](../bounds.tower) and [ray](../ray.tower).

A pixel center can lie exactly on the edge between two texels when a picture is scaled, and
texture units disagree about it. The shader therefore reads the texel itself and first moves
the position by a small step. The step was chosen with 17 pictures of scaled pixel art and
text, 1280 x 720, against pictures that a nearest sampler drew through OpenGL on the same
Radeon graphics. A pixel counts when it is more than 2 of 255 away:

| Step in texels | RTX 3070 against the sampler | Radeon against the sampler | Between the two |
| --- | --- | --- | --- |
| 1/4096 | 1691 | 1786 | 239 |
| 1/32768 | 186 | 114 | 78 |
| 1/65536, used | 149 | 93 | 56 |
| 1/131072 | 160 | 89 | 71 |

lavapipe passes `sprite_conformance` with a step of 1/131072 and fails with 1/1048576.

Most GPUs round outlines to 1/256 of a pixel. Vulkan and WebGPU give a pixel center that is then
exactly on a horizontal outline to the sprite below it, and a window of OpenGL gives it to the
one above. `SpriteView.ties_up` selects the second rule. It moves the outlines down by one
such step and leaves the texels where they are. An outline just above a pixel center can then
gain a row that OpenGL does not draw. A device may round to only 1/16 of a pixel. There
the outline shift rounds away. The interpolation adjustment remains, and
`sprite_conformance` checks the expected pixels in both cases.

## Releasing rendering changes

Start from current `origin/main`, preserve outstanding worker commits and evidence, and validate the change with the affected provider. Fetch again before publication. If main advanced, reconcile the concurrent changes and recheck the affected inputs. Commit the reviewed changes and push directly to `main` with a normal fast-forward push. Follow the [repository workflow](../../../AGENTS.md#workflow-and-evidence).

Record the pushed SHA and its Jenkins main build. For a Playground release, verify that the successful build, archived site checksum and [hosted receipt](https://tower-lang.org/kinmen-build.json) agree on the revision and archive digest. [Playground publication checks](../../../playground/README.md#checks)

The December 2 PR migration is complete. Use the [final integration ledger](../../../docs/evidence/direct_main_20261202.tsv) to find each original PR and its landing commit. The [rendering inventory](../../../docs/evidence/rendering_integration_20261202.tsv) preserves the earlier review assignments and their status at `9e74ffbf`.
