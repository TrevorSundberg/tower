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
failure controls and CPU oracle. Native WARP execution of this smaller fixture
is open. A Windows run must capture the two completed
submissions and both pixel comparisons for the candidate revision.

## Run the shared indirect frame

The frame provider implements `library.graphics.gpu` and `gpu_readback` against a D3D12 direct queue. Link the ordinary application object with one Windows entry that imports `library.graphics.d3d12.frame`. That entry supplies an owned device and root signature, resolves shader names to bytecode and consumes the completed count and mapped RGBA8 rows. The stock application uses the same source as the Vulkan and browser hosts. [Application](../../../examples/playground_indirect/main.tower) · [Frame provider](frame.tower) · [Windows test host](../../../tests/d3d12/shared_sample.tower)

The sample host maps storage group 0 binding 0 to a raw `u0` descriptor table with exactly the requested word range, and uniform group 0 binding 1 to a scalar `b0` root CBV. The shader assets determine this root layout. The provider owns the descriptor heap for each compute binding through fence retirement. It uploads initial bytes before returning the handle, orders successive UAV writes, transitions to `INDIRECT_ARGUMENT`, records `ExecuteIndirect`, and transitions to `COPY_SOURCE` for the packet readback. It snapshots expected bytes during registration. The host receives the mapped pixels only during its callback, after fence value 1. `gpu_present` consumes the frame and releases its COM references. Native issues and contract violations terminate this standalone host with a diagnostic and exit code 1.

`d3d12_frame_native_list`, `d3d12_frame_render_list`, `d3d12_frame_compute_list` and `d3d12_frame_native_buffer` borrow the actual interfaces. A native caller recording its own barriers must restore the state tracked by the frame before returning to shared calls. This host renders to an offscreen RGBA8 texture and copies its rows to `d3d12_sample.rgba`.

From the repository root, prepare the two additional objects alongside `runtime.obj` from the preceding recipe. Use Bash with SPIRV-Cross on PATH.

```bash
out=build/d3d12
cc=bootstrap/linux-x64/towerc
flags=(--jobs 1 --foundation scaffolding/foundation.tower --target x86_64-pc-windows-msvc)
"$cc" scaffolding/examples/playground_indirect/main.tower "${flags[@]}" --emit object -o "$out/sample.obj"
"$cc" scaffolding/tests/d3d12/shared_sample.tower "${flags[@]}" --library -o "$out/provider.obj"
for s in count flat_vertex flat_fragment triangle draw_color; do
  flip=()
  case "$s" in flat_vertex|triangle) flip=(--flip-vert-y);; esac
  spirv-cross "scaffolding/examples/shader_indirect/shaders/$s.spv" --hlsl --shader-model 50 "${flip[@]}" --output "$out/$s.hlsl" || exit 1
done
```

In PowerShell with the x64 Visual Studio developer environment, enter the directory containing these objects and HLSL files. The vertex conversion accounts for Direct3D viewport Y orientation. FXC produces the five entry-specific DXBC files at build time.

```powershell
$fxc = Join-Path $env:WindowsSdkVerBinPath 'x64\fxc.exe'
foreach ($s in 'count','flat_vertex','flat_fragment','triangle','draw_color') {
  $profile = if ($s -eq 'count') { 'cs_5_0' } elseif ($s -in 'flat_vertex','triangle') { 'vs_5_0' } else { 'ps_5_0' }
  & $fxc /nologo /T $profile /E main /Fo "$s.cso" "$s.hlsl"
  if ($LASTEXITCODE) { exit $LASTEXITCODE }
}
link.exe /nologo /machine:x64 /nodefaultlib /subsystem:console /entry:mainCRTStartup /out:d3d12_sample.exe sample.obj provider.obj runtime.obj d3d12.lib dxgi.lib version.lib kernel32.lib ucrt.lib libvcruntime.lib libcmt.lib
if ($LASTEXITCODE) { exit $LASTEXITCODE }
$env:TOWER_D3D12_ADAPTER = 'warp'
.\d3d12_sample.exe
if ($LASTEXITCODE) { exit $LASTEXITCODE }
if ((Get-FileHash d3d12_sample.rgba).Hash -ne 'e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d') { exit 1 }
```

Select `hardware` to request DXGI adapter 0. Both modes print the actual adapter name, IDs, LUID and software flag, and reject a mismatch. Expect count 3, preserved packet guards, 162,000 triangle pixels `f59136ff` and 162,000 clear pixels `112233ff`. Host 11 observed all of these in the Windows x64 executable on Linux through Wine 8, DXVK 2.5.3 and vkd3d-proton 2.14.1. Both DXGI and Vulkan identified the NVIDIA GeForce RTX 4060 Ti, PCI `10de:2805`, NVIDIA driver `620.73.04`, with DXVK's NVIDIA ID masking disabled. Khronos validation 1.4.313 with synchronization checks reported zero validation errors. The Microsoft WARP run belongs to the existing `windows-2022` tooling job and awaits a receipt for the candidate. [Windows tooling job](../../../../.github/workflows/windows_tooling.yml)
