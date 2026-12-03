# Win32 Pong simulation console

The native entry uses the ordinary [Pong game](game.tower) and the [Win32 requested-frame pump](../../library/graphics/win32/README.md). Focus the window and use the physical W/S positions, Up/Down or mouse motion. Space pauses or resumes the frame requests. The console reports the simulated paddle, ball and score. Close the window to exit. The window owns focus and input. A shared renderer is outside this slice.

A presentation passes the measured QPC delta to the shared 120 Hz session. The first delta is zero. Resume uses the elapsed interval and the session's normal clamp and eight-step limit. Opposite directions cancel, and releasing one physical key preserves any other key held in that direction. An absolute motion record is normalized using the current client height. Repeated coordinates do not produce another snap. Focus loss clears held keys and both pending pointer edges, including an edge already retained by a zero-step session. Closing drains the request and reopening starts a fresh session.

## Build and check on Windows x64

Run from the Tower root on the interactive Windows station with the existing WSL distribution, LLVM 22, Windows SDK and MSVC libraries. Keep the mouse and keyboard clear of the test window while the scripted messages are running.

```powershell
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force build/win32_pong | Out-Null
wsl -- sh -c 'cd bootstrap/linux-x64 && sha256sum -c --quiet SHA256SUMS'
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
wsl -- sh -c 'bootstrap/linux-x64/towerc --test scaffolding/examples/pong/game_test.tower --test-details'
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
$llvm = 'C:/Program Files/LLVM/bin'
$sdk = 'C:/Program Files (x86)/Windows Kits/10/Lib/10.0.26100.0'
$vc = 'C:/Program Files/Microsoft Visual Studio/2022/Community/VC/Tools/MSVC/14.44.35207/lib/x64'
& "$llvm/clang.exe" -Wno-override-module --target=x86_64-pc-windows-msvc -c bootstrap/linux-x64/share/tower/runtime-windows-x64.ll -o build/win32_pong/runtime.obj
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& "$llvm/llvm-objcopy.exe" --redefine-sym mainCRTStartup=tower_guest_start build/win32_pong/runtime.obj
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
foreach ($entry in 'main', 'checks') {
    wsl -- bootstrap/linux-x64/towerc "scaffolding/examples/pong/win32_$entry.tower" --emit object --target x86_64-pc-windows-msvc -o "build/win32_pong/$entry.obj"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    & "$llvm/lld-link.exe" /timestamp:0 /subsystem:console /entry:mainCRTStartup "/out:build/win32_pong/$entry.exe" "/libpath:$sdk/um/x64" "/libpath:$sdk/ucrt/x64" "/libpath:$vc" "build/win32_pong/$entry.obj" build/win32_pong/runtime.obj libcmt.lib libucrt.lib libvcruntime.lib legacy_stdio_definitions.lib kernel32.lib user32.lib gdi32.lib dwmapi.lib
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
$out = 'build/win32_pong/checks.log'
$err = 'build/win32_pong/checks.err'
$run = Start-Process -FilePath (Resolve-Path build/win32_pong/checks.exe) -WindowStyle Hidden -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
$null = $run.Handle
if (!$run.WaitForExit(15000)) {
    Stop-Process -InputObject $run
    Get-Content $out, $err
    throw 'Win32 Pong checks timed out'
}
Get-Content $out, $err
if ($null -eq $run.ExitCode) { throw 'Missing Win32 Pong exit code' }
if ($run.ExitCode -ne 0) { exit $run.ExitCode }
if (!(Select-String -Quiet -SimpleMatch 'PASS 12 snapshots' $out)) { throw 'Missing Win32 Pong acceptance receipt' }
& "$llvm/llvm-readobj.exe" --coff-imports build/win32_pong/main.exe
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
```

Expect six portable tests and a native receipt for 12 compared snapshots, including ten paced callbacks, one scripted same-time presentation and the reopened window. The native test sends synthetic messages through USER32, checks translated controls against the scripted inputs, and advances a separate ordinary session with those inputs and the captured deltas. It checks game fields and fixed-step accounting before the next message group. The timer-driven resume must use eight simulation steps and discard excess elapsed time. Per-frame tick deltas vary across runs. These checks use synthetic input and measure neither physical keyboard or mouse transport nor rendering.

Run the simulation console with `& build/win32_pong/main.exe`.
