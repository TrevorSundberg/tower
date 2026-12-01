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

Portable examples need Tower-owned descriptors for shader stages, vertex
formats, buffer usage and binding ranges, pipeline creation, pass boundaries
and submission. The indirect example also needs a storage-write to indirect-read
dependency. Shader source and entry points belong to the project. The backend
selects the target shader representation. A missing shader stage or capability
must report an error at its use site.

For the browser, WebGPU exposes JavaScript objects and asynchronous device and
queue operations. The bridge must marshal the descriptors supplied by Tower,
track the browser objects and propagate failures. The current Playground still
has scene-specific JavaScript that selects pipelines and records passes.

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
