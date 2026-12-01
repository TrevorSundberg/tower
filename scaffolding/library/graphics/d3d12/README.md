# D3D12 recording and submission on Windows x64

Import `library.graphics.gpu` in application recording code. The Windows entry
module imports `library.graphics.d3d12.gpu_commands` to select the provider.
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
program compiles Shader Model 5 bytecode with the system D3DCompiler. DXIL
asset selection and swap-chain presentation for the shared frame examples
remain integration work.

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
19.1.7. The C witness includes Microsoft's headers. Its 177 sizeof, alignment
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
failure controls and CPU oracle. Native WARP execution, a hardware adapter
capture and GPU timings are open. A Windows run must capture the two completed
submissions and both pixel comparisons for the candidate revision.
