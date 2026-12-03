# Win32 frame loop and input

The Win64 owner in [frame_loop.tower](frame_loop.tower) owns its window,
USER32 dispatch, mouse Raw Input registration and waitable timer on one
thread. One loop per process owns the mouse usage registration. Callers keep
the frame state and class name live until return. Frame and input callback
arguments are borrowed until the callback returns.

Call frame_request for one callback. It returns false if a request is already
pending or the owner is closed. The pump clears the request before invoking
the callback, so the callback can request the next frame. Cancellation clears a
pending request. A window close drains the pending request and releases input
before the pump destroys the window and returns. A callback that asks the loop
to close finishes before teardown. The optional shutdown callback releases caller-owned renderer resources
after drain and before the pump destroys the window.

QPC supplies monotonic elapsed ticks and frequency. A positive target rate
selects a fixed phase from the run origin. Each deadline rounds upward to a
clock tick independently, so fractional ticks carry across frames. For a
10 MHz clock at 60 Hz, every third deadline occupies exactly 500,000 ticks.
The owner exposes the longest single interval as `period`. A late callback selects the latest elapsed deadline and reports skipped
periods, including time spent without a request. The next deadline stays on
the original phase and includes callback work time. With target zero, the
pump first requests the DWM refresh period and QPC vblank anchor. When DWM
timing is unavailable, the pump uses the display DC's advertised refresh
rate and reports the fallback through display_phase and composition_status.
This implementation takes one timing sample at startup. The renderer controls
presentation synchronization. Moving across monitors and display-mode changes
are outside this first implementation.

The pump waits on the one-shot timer and its message queue together. A
high-resolution timer is preferred and reported explicitly. With no pending
frame, the pump waits for messages indefinitely. Before drawing, it services
up to 64 pending messages so an input flood still permits a ready frame.

Key events expose the Windows scan code with its extended bit, the virtual key
in x, the edge and the repeat flag. Text is a separate UTF-16 code-unit stream.
Pointer events have client coordinates or Raw Input device-relative deltas.
Button IDs 0 through 4 are left, right, middle, X1 and X2. Axis IDs 0 and 1
are vertical and horizontal wheel. The device field is an opaque handle for
raw relative motion. Zero denotes the merged legacy stream. A release-all
event on focus loss or mouse-device removal tells the consumer to clear
held state. Per-device button and gamepad tracking remain available for a
future provider.

## Build and run

From the repository root on the authorized interactive Windows x64 station
with its existing WSL, LLVM 22, Windows SDK and MSVC libraries, run the
following PowerShell commands. The import library is generated from the
installed system loader's export table. Stop at the first failed command.

```powershell
$ErrorActionPreference='Stop'
New-Item -ItemType Directory -Force build/win32_frame | Out-Null
wsl -- sh -c 'cd bootstrap/linux-x64 && sha256sum -c --quiet SHA256SUMS'
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
wsl -- sh -c 'bootstrap/linux-x64/towerc scaffolding/library/graphics/win32/frame_loop.tower --library --emit object --target x86_64-pc-windows-msvc -o build/win32_frame/loop.obj'
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
wsl -- sh -c 'bootstrap/linux-x64/towerc scaffolding/library/graphics/win32/frame_loop_checks.tower --emit object --target x86_64-pc-windows-msvc -o build/win32_frame/check.obj'
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
$llvm='C:/Program Files/LLVM/bin'
$sdk='C:/Program Files (x86)/Windows Kits/10/Lib/10.0.26100.0'
$vc='C:/Program Files/Microsoft Visual Studio/2022/Community/VC/Tools/MSVC/14.44.35207/lib/x64'
& "$llvm/clang.exe" -Wno-override-module --target=x86_64-pc-windows-msvc -c bootstrap/linux-x64/share/tower/runtime-windows-x64.ll -o build/win32_frame/runtime.obj
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& "$llvm/llvm-objcopy.exe" --redefine-sym mainCRTStartup=tower_guest_start build/win32_frame/runtime.obj
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
$exports = & "$llvm/llvm-readobj.exe" --coff-exports C:/Windows/System32/vulkan-1.dll
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
@('LIBRARY vulkan-1.dll','EXPORTS') + @($exports | ForEach-Object { if ($_ -match '^  Name: (vk\w+)$') { $Matches[1] } }) | Set-Content -Encoding ascii build/win32_frame/vulkan.def
& "$llvm/llvm-dlltool.exe" -m i386:x86-64 -d build/win32_frame/vulkan.def -l build/win32_frame/vulkan.lib
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& "$llvm/lld-link.exe" /timestamp:0 /subsystem:console /entry:mainCRTStartup /out:build/win32_frame/check.exe "/libpath:$sdk/um/x64" "/libpath:$sdk/ucrt/x64" "/libpath:$vc" build/win32_frame/check.obj build/win32_frame/runtime.obj libcmt.lib libucrt.lib libvcruntime.lib legacy_stdio_definitions.lib kernel32.lib user32.lib gdi32.lib dwmapi.lib build/win32_frame/vulkan.lib
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& build/win32_frame/check.exe
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
```

The fixture first checks the CPU bytes and all three no-write controls, then
checks a completed Vulkan readback before the first timing run. It exercises
both an explicit 60 Hz cap and display mode. Each run expects 80 callbacks,
including a resume after cancellation. It checks physical/logical key data,
separate text, signed pointer coordinates, a button, focus/device-loss release,
re-request, duplicate suppression, missed periods after a forced 70 ms stall
and drain on close with a pending request. A second GPU readback in callback
two checks a synthetic key-to-completed-render timing. This is offscreen
completion and excludes scanout and real keyboard transport.

The CPU and Vulkan outputs must each report four RGBA8 pixels of
`11 22 33 ff`, pitch 12, and unchanged `a5` guards and padding. The Vulkan
outputs must first report a submitted command and signaled fence. All
[CPU oracle and reference details](../../../../docs/draw_tower_rgba8_v1.md)
apply. See the [journal](../../../../docs/temporal-opcode-research-journal.md#win32-frame-pump-and-offscreen-rendering-fixture)
for this station's observations and open verification.
