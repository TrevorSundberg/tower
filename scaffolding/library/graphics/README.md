# Tower GPU commands

Application code imports `library.graphics.gpu`. The application build selects
one provider. Its entry module imports both the application and that provider,
so the compiler can see their bodies together. Selection belongs to the build:
a Windows program can select Vulkan even when D3D12 is also installed.

The first shared operations record a draw, one indirect draw or a compute
dispatch. Passes have distinct types. The caller borrows a pass after setting
up its pipeline and bindings. An indirect draw consumes one four-word
`DrawArguments` at a byte offset. A compute dispatch counts workgroups.
Resource ownership, transitions and queue completion stay with the caller
that owns the recording scope. The command layer does not allocate an
encoder, inspect GPU data or submit a second command buffer.

| Provider | Recording call | Native interop |
| --- | --- | --- |
| Vulkan | `vkCmdDraw`, `vkCmdDrawIndirect`, `vkCmdDispatch` | Borrow the recording command buffer and indirect buffer using the typed helpers in [gpu_commands.tower](vulkan/gpu_commands.tower). Native commands can continue on the same command buffer. |
| WebGPU C ABI | `wgpuRenderPassEncoderDraw`, `wgpuRenderPassEncoderDrawIndirect`, `wgpuComputePassEncoderDispatchWorkgroups` | Borrow the render-pass encoder, compute-pass encoder and buffer already owned by the host. The [raw imports](webgpu/raw_commands.tower) use the [webgpu.h declarations](https://github.com/webgpu-native/webgpu-headers/blob/a1dc77409bb2b8bd80540cbf4b8db219e123e909/webgpu.h). |
| D3D12 (Windows x64) | `DrawInstanced`, `ExecuteIndirect`, `Dispatch` | The [COM provider](d3d12/gpu_commands.tower) borrows the command list, resource and a device-owned DRAW command signature. |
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

## Remaining backend work

The three editable Playground projects import `library.graphics.gpu`. Tower
selects vertex formats, shader assets and entry points, pipeline topology,
buffer usages and ranges, copies, passes and draw/dispatch counts. Resources
in this frame API belong to the frame through completion. The indirect sample
binds a four-byte range for compute, orders it before the indirect draw, copies
the result into a map-readable buffer and supplies its expected guard bytes.
The browser resolves a logical shader asset to the project's WGSL file. The
execution worker snapshots foreign input ranges synchronously, then the canvas
owner replays the API calls against WebIDL objects, handles asynchronous
errors and releases resources after completion. Legacy projects with their
own declarations of the former scene-specific imports can migrate by copying
the equivalent calls from the current examples.

The native recording providers above cover three commands on borrowed handles.
Native frame, resource and pipeline creation for this entry-point contract,
native shader asset selection, and a device run of the identical three example
programs on each backend remain outstanding.

Windows x64 recording uses the native COM vtable defined in DirectX-Headers
61c77189. The recording test supplies its own vtable and checks all arguments.
Apple arm64 recording uses the Metal selectors defined by metal-cpp 8cdde68a.
The optimized Darwin calls pass two 24-byte MTLSize values by reference to
caller-owned copies, matching Clang for arm64. Intel macOS requires stack
arguments for this call and needs a separate implementation. Native device
creation and device execution of these providers still need qualification.
The compiler's platform attribute work must resolve disjoint target declarations
before linking and diagnose unsupported combinations. An application should
be able to import the raw API for its selected backend and borrow the same
resources when it uses a platform-specific operation.

The [D3D12 device declarations](d3d12/raw_device.tower) expose
`D3D12CreateDevice`, command queue creation, root signatures and native
compute and graphics pipeline descriptors. Supply DXIL bytes and a root
signature when creating pipelines. The wrapper preserves the signed HRESULT
and the caller's COM output pointer. Link against d3d12.lib on Windows x64.

The [Metal device declarations](metal/raw_device.tower) cover selecting the
system device, compiling MSL source, finding functions, setting the vertex
and fragment functions, creating render/compute pipeline states and uploading
initial buffer bytes. Supply the existing Cocoa strings, descriptors and
error pointers. The caller owns references returned by `new` methods.
