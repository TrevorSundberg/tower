# D3D12 recording and submission on Windows x64

Import `library.graphics.gpu` in application recording code. The Windows entry
module imports `library.graphics.d3d12.gpu_commands` to borrow existing
recording handles, or `library.graphics.d3d12.frame` to own the frame.
Its host can import `library.graphics.d3d12.device` for typed creation and
`library.graphics.d3d12.submission` to close, submit and wait. The selected
provider calls methods on the original COM interfaces. Selection requires no
per-command allocation or backend lookup.

| Shared recording operation | D3D12 operation |
| --- | --- |
| Set render or compute pipeline | Set the corresponding root signature and pipeline state |
| Draw, indirect draw, dispatch | DrawInstanced, ExecuteIndirect with one DRAW argument, Dispatch |
| Copy buffer range | CopyBufferRegion with destination first and 64-bit byte offsets |
| Order compute writes before an indirect draw | ResourceBarrier, UAV to INDIRECT_ARGUMENT on all subresources |

The host creates the root signature, PSOs, resources, queue, allocator, list,
and fence. Supply entry-specific compiled shader bytecode to the PSO descriptor.
The SDK consumes the pointer and byte count during the create call. Keep nested
input arrays, strings and bytecode live until it returns. The conformance
program compiles Shader Model 5 bytecode with the system D3DCompiler. The
shared frame test below reads offline-compiled Shader Model 5 bytecode.

Use `d3d12_gpu_frame`, `d3d12_gpu_render_pass` and `d3d12_gpu_compute_pass`
with a recording graphics command list. The render wrapper also carries a DRAW
signature whose stride is the size of one shared DrawArguments. The native
escapes return the same list, root/PSO pair and resource. For example, the
qualification fixture binds a compute root UAV at parameter zero on the list
borrowed from the compute pass. Applications can keep that operation in their
target entry module. Calls that follow it see the changed native binding.

## Ownership and completion

Each successful native creation returns one COM reference. Supply an empty
output slot to typed creation helpers. The raw device entry also supports the
SDK feature probe with a null output. Recording wrappers borrow their handles.
Keep the signature, allocator, command list, both PSO objects, heaps and all
referenced resources alive through the last submission that uses them. End a
map with Unmap and release each owned reference once with `d3d12_release`.
It clears the caller's slot before calling Release. A borrowed escape adds
zero references. [D3D12CreateDevice](https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nf-d3d12-d3d12createdevice)

`d3d12_submit_and_wait` takes an exclusively coordinated, increasing fence
value. Close can fail before ExecuteCommandLists. After execution, the queue
signals the fence and SetEventOnCompletion with a null event blocks for that
value. The result preserves a signed HRESULT, a submitted flag, the observed
completion value and a retirement flag. When submitted is true and retired is
false, retain the owners and establish a new queue completion point or confirm
device removal before releasing them. Confirmed device removal permits cleanup
and returns failure. Check status before mapping. [Fence wait contract](https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nf-d3d12-id3d12fence-seteventoncompletion)

## ABI and link evidence

The cross-build used Microsoft.Windows.SDK.CPP and Microsoft.Windows.SDK.CPP.x64
10.0.26100.3916 (SDK headers 10.0.26100.0), MSVC CRT 14.44.35207 and LLVM
19.1.7. The C witness includes Microsoft's headers. Its 199 sizeof, alignment
and offsetof values matched the compiled Tower values. Changing the first
SDK value made the layout comparison return 1. [SDK witness](../../../tests/d3d12/layout_sdk.c)

| Windows x64 type | Size (bytes) | Selected byte offsets |
| --- | ---: | --- |
| D3D12_SHADER_BYTECODE | 16 | BytecodeLength 8 |
| D3D12_COMPUTE_PIPELINE_STATE_DESC | 56 | CS 8, CachedPSO 32, Flags 48 |
| D3D12_GRAPHICS_PIPELINE_STATE_DESC | 656 | VS 8, PS 24 |
| D3D12_RESOURCE_DESC | 56 | Alignment 8, Width 16, DepthOrArraySize 28 |
| D3D12_RESOURCE_BARRIER | 32 | Transition 8 |
| D3D12_TEXTURE_COPY_LOCATION | 48 | PlacedFootprint 16 |

Device creation uses the SDK export with adapter in RCX, feature level in EDX,
IID pointer in R8 and output slot in R9. Link with d3d12.lib. The tested SDK
import library resolves D3D12CreateDevice to d3d12.dll ordinal 101. COM
methods take the interface as the first argument. The native C caller and
Tower code both use vtable byte offsets 96, 112 and 472 for DrawInstanced,
Dispatch and ExecuteIndirect. The latter passes the argument-buffer offset as
a 64-bit stack argument. For GetCPUDescriptorHandleForHeapStart the SDK's
Windows C vtable takes the destination address after the heap pointer. The
by-value handle passed to ClearRenderTargetView occupies one integer register.
The release object and link map are in assignment 9ca18bc7. [Microsoft x64 calling convention](https://learn.microsoft.com/en-us/cpp/build/x64-calling-convention)

## Reproduce

From the checkout on the supported Linux x64 bootstrap host, prepare the two
objects for Windows. The repository bootstrap and the matching target runtime
are sufficient. The SDK witness is compiled on Windows by the existing
Windows tooling workflow.

```sh
set -eu
mkdir -p build/d3d12
bootstrap/linux-x64/towerc scaffolding/tests/d3d12/clear.tower --emit object \
  --target x86_64-pc-windows-msvc --foundation scaffolding/foundation.tower \
  --jobs 1 --optimized-ir build/d3d12/clear.ll -o build/d3d12/clear.obj
clang-19 --target=x86_64-pc-windows-msvc -O2 -ffreestanding -fno-builtin \
  -mllvm -disable-loop-idiom-all -c bootstrap/linux-x64/share/tower/runtime-windows-x64.ll \
  -o build/d3d12/runtime.obj
bootstrap/linux-x64/towerc --test scaffolding/tests/gpu_recording/d3d12_test.tower \
  --jobs 1 --foundation scaffolding/foundation.tower
bootstrap/linux-x64/towerc --test scaffolding/tests/d3d12/submission_checks_test.tower \
  --jobs 1 --foundation scaffolding/foundation.tower
```

In an x64 Visual Studio Developer Command Prompt with the checkout and those
objects, run these commands from the repository root. Stop on any nonzero exit.

```bat
cl /nologo /O2 /c /Fobuild\d3d12\layout.obj scaffolding\tests\d3d12\layout_sdk.c
link /nologo /machine:x64 /nodefaultlib /subsystem:console /entry:mainCRTStartup ^
 /out:build\d3d12\clear.exe build\d3d12\clear.obj build\d3d12\layout.obj build\d3d12\runtime.obj ^
 d3d12.lib dxgi.lib d3dcompiler.lib version.lib kernel32.lib ucrt.lib libvcruntime.lib libcmt.lib
dumpbin /imports build\d3d12\clear.exe
build\d3d12\clear.exe
```

The executable explicitly selects WARP, checks its software flag and records
its DXGI description, vendor/device IDs, LUID and loaded driver file version.
Each of two submissions requires fence value 1 on its own fence. The first
expects four RGBA8 pixels of `11 22 33 ff`. The second dispatches one
workgroup, checks the four generated DRAW words `3,1,0,0` and expects four
pixels of `ff 00 ff ff`. Both copies use a 256-byte GPU row pitch and preserve
all guard and padding bytes in the CPU destination at pitch 12. The original
CPU short-pitch, short-span, short-source and second-row marker controls run
before device creation. An HRESULT or data mismatch exits nonzero. [Draw/Tower contract v1](../../../../docs/draw_tower_rgba8_v1.md)

Host 11 verified the cross-link, release call sites, SDK layouts, submission
failure controls and CPU oracle. The Windows tooling job subsequently passed the SDK layout, WARP submission and readback check at `f8dff50b`. [Windows result](https://github.com/TrevorSundberg/tower/actions/runs/46581085202)

## Run the shared indirect frame

The frame provider implements `library.graphics.gpu` and `gpu_readback` against a D3D12 direct queue. Link the ordinary application object with one Windows entry that imports `library.graphics.d3d12.frame`. That entry supplies an owned device and root signature, resolves shader names to bytecode and consumes the completed count and mapped RGBA8 rows. The stock application uses the same source as the Vulkan and browser hosts. [Application](../../../examples/playground_indirect/main.tower) · [Frame provider](frame.tower) · [Windows test host](../../../tests/d3d12/shared_sample.tower)

The host resolves the tuple of module, entry and stage to one Shader Model 5 file and its resource layout. The saved application uses the entries in the first column. Single-stage modules use `main`. Both forms use the checked SPIR-V assets from the indirect example.

| Saved entry in `draw` | Single-stage module | Logical buffer (group, binding) | D3D12 register in space 0 | Root parameter |
| --- | --- | --- | --- | --- |
| `vertex_count` | `count` | storage (0, 0) | compute raw UAV `u0` | 0, descriptor table |
| `flat_vertex` | `flat_vertex` | internal draw bases | vertex CBV `b1` | 2 |
| `flat_fragment` | `flat_fragment` | none | none | — |
| `uniform_vertex` | `triangle` | internal draw bases | vertex CBV `b1` | 2 |
| `uniform_fragment` | `draw_color` | saved uniform (0, 1), single-stage uniform (0, 0) | pixel CBV `b0` | 1 |

The provider validates frame ownership, the active pipeline, logical binding and byte range before recording. The count shader receives a raw UAV over the requested word range. The scalar pixel CBV reads four bytes at a 256-byte-aligned offset. Selecting a pipeline clears its binding state. The flat fragment entry accepts no buffer. Unsupported module, entry, stage, binding and range requests produce a diagnostic and failure.

The direct queue orders uploads, compute writes, the indirect draw and readback. At the transition to indirect use, the argument buffer enters the combined indirect-argument and copy-source read state. To supply the absolute vertex index used by the shared shaders, SPIRV-Cross adds its vertex-info cbuffer to both vertex entries. For an indirect draw the list copies the last eight bytes of the selected DRAW packet into a frame-owned constant buffer and transitions it to vertex/constant read before `ExecuteIndirect`. The source GPU buffer supplies both the DRAW arguments and these base values. Each later copy transitions the scratch buffer back to copy destination. Direct draws supply their explicit base values through the same vertex CBV. Pending uploads, descriptor heaps and resources stay live through fence completion.

The native escapes `d3d12_frame_native_list`, `d3d12_frame_render_list`, `d3d12_frame_compute_list` and `d3d12_frame_native_buffer` borrow the actual interfaces. A caller recording its own barriers must restore the tracked state. The sample host writes the complete guarded packet and the active RGBA8 rows after fence value 1, then compares them to independently supplied files. The mapped pointers are borrowed during the callbacks. `gpu_present` consumes the frame.

### Run the matrix

Use the existing Windows tooling workflow. On its Linux preparation host with LLVM 19, a C linker and SPIRV-Cross, run from the repository root:

```bash
PATH="/usr/lib/llvm-19/bin:$PATH" bash scaffolding/tests/d3d12/prepare_indirect.sh build/msvc_cases
clang-19 --target=x86_64-pc-windows-msvc -O2 -ffreestanding -fno-builtin \
  -mllvm -disable-loop-idiom-all -c bootstrap/linux-x64/share/tower/runtime-windows-x64.ll \
  -o build/msvc_cases/d3d12_runtime.obj
```

Transfer the resulting objects, HLSL, `cases.csv` and `oracles` directory together. From that directory in an x64 Visual Studio developer shell, run the following, supplying the checkout path.

```powershell
& "$checkout/scaffolding/tests/d3d12/check_indirect.ps1"
```

The Windows step checks FXC's disassembly for each resource declaration, selects WARP and logs the selected DXGI adapter, software flag and driver version. Each successful process compares all 284 packet bytes and all 324,000 pixels against the native Tower CPU fixture. The checked-in packet files also gate the generated references. Both layouts run count 3, the count-zero edit and the first-vertex-4 edit in both color modes. Two controls put the uniform at byte 256 with a different first word. Two more swap only the guest binding and require the specific binding diagnostic and exit 1. The Windows artifact retains per-case captures and logs, compiled shaders, disassembly and the stock executable with its reference files. [Windows tooling job](../../../../.github/workflows/windows_tooling.yml)

Native Windows WARP passed all 14 draw cases and both wrong-binding controls at `58bd9797` with FXC's default optimization. Every captured image and guarded packet matched the Wine 8 run on an NVIDIA RTX 3070. That run used DXVK 2.5.3 and vkd3d-proton 2.14.1 and required FXC `/Od` for the uniform fragment shader. [Windows run and artifacts](https://github.com/TrevorSundberg/tower/actions/runs/46624364718)

## Two bound vertex streams

The Windows tooling job also builds the ordinary 64×32 vertex-color guest,
changes `swap_colors` to true in a copy, then compiles a restored copy.
The test host resolves `draw/bound_vertex` without a vertex constant buffer.
SPIRV-Cross translates the checked vertex and flat fragment modules to Shader
Model 5 HLSL. The vertex translation flips Y for the D3D viewport. FXC's
input signature must contain signed `TEXCOORD0.xy` and unsigned
`TEXCOORD1.x`. [Guest](../../../examples/playground_vertex_color/main.tower) · [Tower stage and oracle contract](../../../examples/shader_vertex_color/README.md#checked-interface)

| Input | D3D12 layout and command |
| --- | --- |
| Six signed XY pairs | Slot 0, `DXGI_FORMAT_R16G16_SINT`, per-vertex, offset 0, stride 4, view size 24 |
| Six unsigned color words | Slot 1, `DXGI_FORMAT_R32_UINT`, per-vertex, offset 0, stride 4, view size 24 |
| Color copies | Copy 24 bytes from source to bound buffer. The edit adds two 4-byte copies, from byte 0 to 12 and from byte 12 to 0 of separate resources. |
| Draw and readback | Bind both views, issue `DrawInstanced(6,1,0,0)`, copy the RGBA8 target at row pitch 256 and map after fence 1. |

After preparing the provider and Windows runtime objects as above, run this
from the Linux checkout with SPIRV-Tools, SPIRV-Cross and a C linker with
dependency-file support.

```sh
mkdir -p build/msvc_cases/vertex
make -C build/msvc_cases/vertex -f "$PWD/scaffolding/tests/d3d12/vertex.mk"
```

The normal Windows job transfers the three guest objects, the HLSL and both
oracle images. From the transferred `vertex` directory, with the parent
directory holding `provider.obj` and `d3d12_runtime.obj`, run the following
in an x64 Visual Studio developer PowerShell with Ninja on PATH.

```powershell
& "$checkout/scaffolding/tests/d3d12/check_vertex.ps1"
```

The default adapter is WARP. An explicit `-Adapter hardware` requests DXGI
adapter zero and requires its software flag to be clear. The checker writes
the adapter and completion logs and all 8,192 bytes per frame to `captures/`.
On Wine 8 with vkd3d-proton 2.14.1 and an RTX 4060 Ti, the original and
restored captures both matched `dbd33a51a2f6a24bea0dbbf5c6c1192dd4cb03f94a1a751d38bb8b8aa359272c`.
The edited capture matched `7f2612ae3fee4edad654a581446daece2988e6a118bf4ee0f1e84016bbf05233`.

### Direct draw bases

For vertex stages that consume the first vertex and instance, the D3D12 frame
allocates 256-byte constant-buffer slots from persistently mapped 64 KiB upload
pages. Every recorded direct draw gets a distinct slot. The queue fence
precedes page retirement. An indirect draw still copies its GPU-produced bases
from the command buffer.

After preparing the indirect cases, run `bash scaffolding/tests/d3d12/prepare_direct.sh build/msvc_cases`. It uses the development driver at `build/native_host/towerc` to compile the instance-aware vertex stage. Set `TOWER_SHADER_COMPILER` to use a driver built from the same source at another path.
The Windows tooling workflow runs `check_direct.ps1` after compiling the
Tower-derived shaders. In both saved and generated layouts it interleaves four
indirect draws with 516 direct draws, crosses two page boundaries, and compares
the complete frame and guarded argument buffer with the Tower references.

Native Windows WARP passed both draw-base layouts and all three two-stream
frames at `17c6434b` using Microsoft Basic Render Driver 6.2.20348.5756.
The original, swap and restore matched all 8,192 bytes per frame. Each layout
matched the full 324,000-pixel direct-draw image and 284-byte indirect buffer.
[Windows tooling run](https://github.com/TrevorSundberg/tower/actions/runs/46645761885)

### Checked vertex and instance indices

The native shader compiler accepts
`vertex(index: i16, instance: u32, position: ClipPosition*): u32`.
The resolved scalar parameters correspond to Vulkan `VertexIndex` and
`InstanceIndex` in declaration order. The final pointer receives the four
i16 clip coordinates. The return supplies the flat u32 at location zero.
The instance value includes the first instance of the draw.
[Tower vertex entry](../../../examples/shader_indirect/shaders/instance_vertex.tower)

Build the driver from this revision and run from the checkout root.

```sh
bash playground/scripts/build_linux_x64.sh build/instance-driver
s=scaffolding/examples/shader_indirect/shaders
build/instance-driver/towerc "$s/instance_vertex.tower" --target vulkan1.1 \
    --shader-stage vertex --entry vertex -o instance.spv
spirv-val --target-env vulkan1.1 instance.spv
spirv-cross instance.spv --hlsl --shader-model 50 --flip-vert-y \
    --hlsl-support-nonzero-basevertex-baseinstance \
    --hlsl-basevertex-baseinstance-binding 1 0 --output instance.hlsl
```

In an x64 Windows SDK shell, compile the translated entry offline.

```bat
fxc /nologo /T vs_5_0 /E main /Fo flat_vertex.cso /Fc instance.asm instance.hlsl
```

The SM5 instructions add b1.x to `SV_VertexID` and b1.y to `SV_InstanceID`
once each. The existing direct page writer and indirect copy provide those
two u32 words. The single-instance page reference comes from
`oracles/direct instance` after running `prepare_direct.sh`.
`oracles/direct three-instances` emits the reference when all draws have
three instances and the indirect first instance is seven. Both commands
write tight RGBA8 rows to stdout. The [qualification record](../../../../docs/temporal-opcode-research-journal.md#checked-instance-index-for-vertex-draws)
identifies the toolchain, artifact hashes and guarded captures.

## Perspective shader assets

The 64×32 guest opens the logical modules `vertex` and `fragment` and requests
`main` from each. The build selects `smooth_vertex.tower` export `perspective`
and `smooth_fragment.tower` export `pixel`. The second package uses the same
vertex bytecode with `literal_factors.tower` export `three_quarters` for its
fragment. All three SPIR-V modules have the same hashes as their Vulkan and
Metal inputs. [Guest source](../../../examples/shader_vertex_color/webgpu/perspective/main.tower) · [Reference hashes](../../../tests/d3d12/perspective.sha256)

| Stage | D3D12 interface |
| --- | --- |
| Vertex input | Slot 0 supplies signed clip W and Y as R16G16_SINT at TEXCOORD0.xy. Slot 1 supplies R32_FLOAT red at TEXCOORD1.x. Each stream has offset 0 and stride 4. |
| Rasterizer | Clip position is (-3, -Y, 0, W) at SV_Position. SPIRV-Cross applies the Y flip once. TEXCOORD0 carries one perspective-interpolated float to the pixel stage. |
| Pixel output | SV_Target0 receives (red, 0, 0, 1) or (0.75 × red, 0, 0, 1) before RGBA8 UNORM conversion. All three stages have zero shader resource bindings. |

Prepare the guest, its Windows host and the SDK shader inputs from the checkout
on Linux x64 with LLVM 19, SPIRV-Tools and SPIRV-Cross on PATH.

```sh
mkdir -p build/msvc_cases/perspective
make -C build/msvc_cases/perspective -f "$PWD/scaffolding/tests/d3d12/perspective.mk" -j3 stock
```

The `shaders` target alone builds the HLSL and honors Tower import depfiles.
`stock` also checks the three published SPIR-V hashes. In an x64 SDK developer
PowerShell with Ninja on PATH, change to the transferred `perspective` directory
and run the following. The frame check also uses the normal Windows runtime
object `../d3d12_runtime.obj` from the preparation job.

```powershell
& "$checkout/scaffolding/tests/d3d12/check_perspective.ps1"
```

Use `-ShadersOnly` to package the CSOs and inspect FXC's optimized disassembly.
Each package directory holds `vertex.cso` and `fragment.cso`.
The full check defaults to WARP. `-Adapter hardware` selects DXGI adapter zero
and checks its software flag. The same executable submits the original and
three-quarter shaders and restores the original pair. It saves each complete
capture after fence 1. The independent rational oracle checks every pixel,
including alpha and exact red at (13,6), (17,7), (10,11) and (13,13). The reds
must be 29/60/34/58 or 22/45/26/44 respectively. A control must reject the
three-quarter capture under the original oracle. [Pixel oracle](../../../examples/shader_vertex_color/window_reference.tower)

The same PowerShell check also links a Win32 swapchain host. It calls the
unchanged guest five times on one visible HWND and direct queue. At 64×32
and 96×48 it draws both FXC packages, then restores 64×32 and the original
fragment. Each call obtains the current DXGI buffer, checks its resource
description against the client, draws into its RTV and copies the active
RGBA rows before returning it to PRESENT. The frame fence precedes the map
and release. After Present the host signals a second, monotonically increasing
queue fence and checks completion before the next draw or resize. The host
requires S_OK from Present and ResizeBuffers. The
scaled backbuffer must fail the original oracle at each size.

Run the same preparation and PowerShell commands above on an **interactive
Windows desktop** with the window unobstructed. The five
`captures/window_*.rgba` files contain fenced backbuffer pixels. The matching
`.bgrx` files come from a top-down desktop BitBlt after Present. The observer
retries while composition catches up and checks every RGB pixel against the
same rational reference. Its fourth byte is reserved. The log records the
selected adapter, buffer index, client and resource dimensions, footprint
pitch, fence value, HRESULTs and pixel checks. These desktop captures cover
the OS-visible client. Physical scanout requires an independent observation
of the display output.

## Pinned DXIL count dispatch

The Windows tooling job links a separate guest for the precompiled
`count:vertex_count` compute stage from b0290d3c. Its host requests WARP
and records the selected DXGI adapter and loaded driver. Before
`CreateComputePipelineState`, the resolver checks the Windows x64,
D3D12, cs_6_0 manifest pin and payload using `shader_asset_matches`.
It passes the same verified buffer to D3D12 while the buffer is live.
[Input package](../../../tests/d3d12/count_package/) · [Tower guest](../../../tests/d3d12/count_dispatch.tower)

From the checkout root, prepare the two objects beside the existing Windows
tooling inputs using the checked-in bootstrap and LLVM 19.

```bash
out=build/msvc_cases/dxil
mkdir -p "$out"
flags=(--target x86_64-pc-windows-msvc --jobs 1 --foundation scaffolding/foundation.tower --emit object)
bootstrap/linux-x64/towerc scaffolding/tests/d3d12/count_dispatch.tower "${flags[@]}" --depfile "$out/count_dispatch.obj.d" -o "$out/count_dispatch.obj"
bootstrap/linux-x64/towerc scaffolding/tests/d3d12/count_sample.tower "${flags[@]}" --library --depfile "$out/count_sample.obj.d" -o "$out/count_sample.obj"
```

On the Windows job, run the following in its x64 SDK developer shell
from `MSVC cases/dxil`. The preceding preparation and indirect checks
supply `../d3d12_runtime.obj` and the FXC cs_5_0 negative input
`../count.cso`. The package lives in the checkout.

```bat
powershell -NoProfile -ExecutionPolicy Bypass -File "..\..\scaffolding\tests\d3d12\check_count.ps1"
```

Five workgroups transform five u32s bound at byte offset 16. The frame
copies the entire 44-byte buffer, then checks the fence's completed value
before mapping. The CPU calls the original Tower function on each input.
The expected words, including guards, are
`11 22 33 44 | 3 51 0 2147483651 4294967293 | 55 66`.
The same submission clears a 2×2 RGBA8 target to `11 22 33 ff` and
checks both rows at CPU pitch 12. The test saves the packet, the 32-byte
guarded pixel result, and the adapter/fence log under `captures/<case>/`.
The stock and restored cases must match both CPU digests. The SPIR-V,
SM5 DXBC, missing-file and damaged-file cases must refuse admission
with their expected diagnostics and leave no readback.
[RGBA8 contract and CPU reference](../../../../docs/draw_tower_rgba8_v1.md)

## Surface-free command batches

A host importing `library.graphics.d3d12.frame` also supplies the ordinary
`gpu_begin_commands` and `gpu_submit` guest entries. Each batch owns a
direct queue, allocator, list, fence and root signature. A batch can create
buffers, bind a compute pipeline, dispatch, copy and register expectations.
End the compute pass before submitting. Submit closes the list, executes it,
waits for its fence, checks the mapped expectations and releases the owners.
The batch allocates no render target, RTV heap, DRAW signature or pixel staging
buffer.

For synchronous inspection, import `library.graphics.d3d12.command_batch`
and implement `d3d12_host_command_owner`. Return a fresh owner from
`d3d12_command_owner()`. Set its `trace` flag for the actual UAV descriptor,
dispatch, buffer copy and fence values. Its optional `observe` callback
borrows the compared bytes until it returns, before Unmap. The
[guarded word host](../../../tests/d3d12/word_sample.tower) saves that range.

The [Windows workflow](../../../../.github/workflows/windows_tooling.yml)
packages the stock, edited and restored guest sources on Linux. The checked
project requests `webgpu/mix_word` at device entry `main`. Its sidecar selects
the Tower export `mix_word` in `transforms.tower`. The common packager selects
the Windows D3D12 provider and DXV validates its cs_6_0 output. The build embeds
each manifest digest in the matching provider object. A damaged module or an
edited package supplied to the stock executable fails before PSO creation.

From the repository root with the Linux development compiler, jq and the
[shader SDK](../../../examples/shader_package/README.md#build-a-stage), prepare
the inputs alongside the workflow's Windows runtime object.

```sh
TOWER_SHADER_COMPILER=build/native_host/towerc bash scaffolding/tests/d3d12/prepare_words.sh \
    build/msvc_cases/words "$SHADER_SDK"
```

In the x64 Visual Studio developer shell, run the following in the downloaded
`MSVC cases/words` directory.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "..\..\scaffolding\tests\d3d12\check_words.ps1"
```

The expected trace is a raw UAV starting at element 64 for nine elements,
one (9,1,1) dispatch, a 304-byte copy from offset zero to offset zero, fence 1,
and a 304-byte comparison. The CI check compares the captured bytes' digest
against the independent CPU fixture for each variant. The first 256 and last
12 bytes are guards. Adapter identification, driver version and captures are
in the per-case logs and artifacts.

The same commands prepare and check the indexed `words.scatter_words` project.
The Linux preparation retains DXC reflection for u23/space3 and u7/space1.
The Windows check deserializes each root signature, checks its UAV table,
dispatches one workgroup and compares each complete 28-byte readback with the
CPU digest. Supplying the other package or changing just the guest register or
space must exit 1 before dispatch. [Packets and CPU oracle](../../../examples/shader_compute/indexed/README.md#run-both-inputs)

## Perspective pipelines from resident DXIL

Import `library.graphics.d3d12.memory_shader`. Initialize two
`D3D12GraphicsShader` owners with `default`. Pass each owner's address and
a `GpuGraphicsShaderInput` to `d3d12_shader_memory`. The input describes
a live allocation and a byte interval (capacity, offset, size), a D3D12Dxil
format, a vertex or fragment stage and device entry `main`. This path accepts
the resource-free perspective interface at varying location zero. The producer
supplies checked interface metadata. Admission checks the DXBC part table,
the SM6.0 DXIL program kind and the bounds of its bitcode. DXV validates the
published shader programs during fixture preparation.

Successful handoff copies the selected bytes once. The caller may overwrite
or free the source immediately. Keep the two single-owner values alive across
deferred or repeated calls to `d3d12_render_pipeline_memory`. Supply the
ordinary frame, topology and vertex streams, and an empty output handle.
Check the signed HRESULT before using the handle with `gpu_set_render_pipeline`.
A failed call leaves existing pipelines usable. Dispose each shader once with
`d3d12_dispose_graphics_shader` after the final create. The frame holds the
native PSOs and strides through submission and fence retirement.

The existing perspective Windows check exercises both file and resident inputs.
From the Linux perspective build directory used above, reproduce the pinned
stages with DXC v1.8.2505.1 and the stock SPIRV-Cross HLSL. Set `checkout`
to the repository root and put that SDK's dxc and dxv on PATH.

```sh
set -eu
make -f "$checkout/scaffolding/tests/d3d12/perspective.mk" -j1 stock
dxc -T vs_6_0 -E main -Fo vertex.dxil vertex.hlsl
dxc -T ps_6_0 -E main -Fo fragment.dxil fragment.hlsl
dxv vertex.dxil
dxv fragment.dxil
sha256sum -c "$checkout/scaffolding/tests/d3d12/perspective_dxil/SHA256SUMS"
```

Run `check_perspective.ps1 -CheckLinkInputs` as above on Windows. The sample
uses the same guest object with its pipeline request routed to the fixture.
Each mode creates two PSOs on one frame and selects one for the ordinary draw.
The memory cases release the producer buffers before PSO creation, reject bad
inputs with the PSOs live and dispose both shader owners before recording the
draw. Each of the four `captures/dxil_*.rgba` files must contain 8,192 bytes,
pass the existing rational reference after fence 1 and match the file-backed
capture on that adapter. QPC output reports host-side handoff and each PSO
creation in ticks with the counter frequency.
