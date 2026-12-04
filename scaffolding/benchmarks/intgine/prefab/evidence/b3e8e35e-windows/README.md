# Four-node prefab correctness on Windows

Intgine manager assignment `e82df910-27a1-4de5-9987-27f887bd04ee`.
Inputs came from detached Tower revision
`b3e8e35e082e5f277a46a5ec05fbb78d4f8a7913`.

Both processes exited 0 and emitted `0`, `24`, `816`, `1599000` for
0, 1, 17 and 1025 groups respectively. Comparison used ASCII bytes with
CRLF converted to LF only. Both retained their final newline. Tower stdout
and the checked-in oracle were already byte-identical. Unity wrote CRLF.

The licensed Editor was 6000.6.8f1 (237b6593792b), with Burst 2.0.0,
Entities 6.6.0 and Collections 6.6.0. The positive project contained only
the fixture C# under Assets at setup, with the exact entity_iteration
manifest, lock and ProjectVersion. The resolved lock remained byte-identical
in both projects. The positive source used read-only job inputs and
completed the scheduled job before reading the result. The managed
`BurstDiscard` fallback leaves the result marker unset, so a receipt
requires successful Burst execution at each of the four sizes. No unsafe
or safety-disable override was used. The receipt is written after the
independent parent/peer remapping, membership, enablement, source
independence, removal and teardown assertions. Tower exercised the
corresponding fixture checks, with an explicit active payload predicate.

Run the Editor as follows after copying only `PrefabCheck.cs` and the
three project inputs described above. Use a short disposable project path.
The original deeper workspace path produced Unity package asset import
`DirectoryNotFoundException` errors despite exit 0 and a receipt. That
attempt was excluded and its log retained.

```powershell
$env:INTGINE_PREFAB_OUTPUT = "$run/positive.txt"
Start-Process $unity -WindowStyle Hidden -Wait -PassThru -ArgumentList @(
    '-batchmode', '-nographics', '-quit', '-projectPath', "$run/positive",
    '-executeMethod', 'IntgineComparison.PrefabCheck.Run',
    '-logFile', "$run/positive.log")
```

The local negative project added
`manager.SetComponentEnabled<Part>(left, false);` immediately after
`manager.AddComponent<Marker>(left);`, before the inherited-enable assertion.
Run the same command with a separate project, log and output path. The
control exited 1 with `InvalidOperationException: inherited enable bits`
and produced no receipt. The mutation stayed outside the checkout.

Both programs ran on the same Intel Core Ultra 9 285K Windows x64 host
(24 cores, 24 logical CPUs, Windows build 26200). The pinned checkout's
Tower-built development compiler ran under Ubuntu WSL2 x86-64
(6.6.87.2-microsoft-standard-WSL2) with clang-19 19.1.1 for object emission.
The optimized target was `x86_64-pc-windows-msvc`. Windows LLVM 22.1.5
and SDK 10.0.26100.0 linked the Windows executable, which ran in Windows.
From the pinned checkout, with `$wslOut` the WSL spelling of `$out`:

```powershell
wsl -- bootstrap/linux-x64/towerc scaffolding/benchmarks/intgine/prefab/check.tower `
    --jobs 4 --target x86_64-pc-windows-msvc --cc clang-19 `
    --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower `
    --emit object --optimized-ir "$wslOut/tower.opt.ll" -o "$wslOut/tower.obj"
& "$llvm/clang.exe" --target=x86_64-pc-windows-msvc -Xclang -triple -Xclang `
    x86_64-pc-windows-msvc -O2 -c bootstrap/linux-x64/share/tower/runtime-windows-x64.ll `
    -o "$out/runtime.obj"
& "$llvm/lld-link.exe" /machine:x64 /subsystem:console /entry:mainCRTStartup `
    /nodefaultlib "/out:$out/tower.exe" "$out/tower.obj" "$out/runtime.obj" `
    "$sdk/um/x64/kernel32.lib" "$sdk/ucrt/x64/ucrt.lib"
Start-Process "$out/tower.exe" -WindowStyle Hidden -Wait -PassThru `
    -RedirectStandardOutput "$out/tower.txt" -RedirectStandardError "$out/tower.stderr"
```

Full Editor logs and raw Unity output are retained on the assigned host
under `C:/Users/Trevo/pf-837f077f/`. Tower output, executable, optimized
IR, link inputs, build log and the excluded first Editor log are in the
assigned checkout's `.git/prefab-run/`. See [raw digests](raw.sha256).
No runtime code changed. Qualification covers this fixture only.
Performance, temporal execution, private-source parity and general engine
ECS parity are outside its evidence. The standalone simulation, .NET host
and physics retain their existing dependencies.
