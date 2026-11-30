### Win64 three-quarter triangle — owner migration pause, 2026-11-30

Rendering host 2 (`e371847a0c48`), assignment `f265b0c6-db63-40bc-a61d-01dd6d58db73`.
Checkout `/home/agent/.openhands/worktrees/f265b0c6-db63-40bc-a61d-01dd6d58db73/2eb15084-1c7a-4d8e-ac8c-3b9653b274e8`.
Branch `rendering/windows-three-quarter` has one unpublished commit,
`f194aface5dbd2e7ea9f7e6a9a944df69d3085f5`, based on `fc2329c8e6e4ccadbb3e8070ff640df6cd818618`.
The last fetch found `origin/main` at `c79d00c96d55c7c80b8328c464ce927307883404`.
The Win64 packager and observer are committed. The Windows transitions workflow,
`check_transitions.ps1` and this journal entry are saved as working changes.
The sealed candidate is untracked at `docs/evidence/three-quarter-window-win64.zip`,
SHA-256 `ce5507feeef775b864c7cac956c66a5146b962a481b94bf745697643e677cf2a`.
The existing flat and unscaled archives retain their published digests.

The supplied Linux evidence archive (`a8e4e4cc59b8199c16d84c7595c52ec48f93fc27c39a261d653ca79b26c02241`)
passed all 254 indexed hashes. The checked bootstrap built both PEs and the packaged
bb8ff1d4 compiler built the shaders via `scaffolding/examples/build_vulkan_window_win64.sh OUT --three-quarter`.
Wine 8 on RTX 3060, driver 615.71.09, passed original, C and resize on one HWND
at 64×32, 64×32 and 192×96. All 22,528 RGBs matched the retained Linux captures.
The three images differed from unscaled at 160, 160 and 1,438 red bytes.
The trace extracted the 880-byte vertex module
`fc6e7255aec78c1d23dd93e13ae3cacd6e9cb5eac28a314650df3fee690f8ad7`
and 384-byte fragment `79d06d1dc93a4795f6d5832af1a864aad3f8874228284072a07027416b8c452c`.
Pipeline 41 used modules 39 and 40. All 25 submits and presents and 50 fence waits succeeded.
Flat and unscaled PE controls passed.

Wine software Vulkan passed separately on Mesa llvmpipe (33 presents) and the
workflow's Windows SwiftShader DLLs (31 presents). In a second SwiftShader
run the harness sized the visible game to 136×39 before starting the observer.
Original, C and 264×103 resize passed on the same HWND, with 71 successful
presents. PowerShell 7.4.13 verified the complete shader words and the bound
pipeline against both real API dumps. Linux ASan and LLVM bounds instrumentation
covered the host row fixture. Win64 sanitizer coverage and native Windows execution
remain open. The sealed unscaled package has its own earlier native result.

The last live test deliberately ran the scaled observer against unscaled output.
It exited 1 at (8,4). The matching observer recovered on the same game, verified
all three captures and posted WM_CLOSE. Game and matching observer exited 0.
A separate valid 384-byte half-scale substitution failed the game digest and
the PowerShell trace comparison. Initial staging failures and logs are retained
under `build/winq/evidence`. Raw timings include one warm-up and three measured
checked launches per arm at CPU affinity 0 and 0–3 on the Ryzen 5 3600.

Handoff artifacts include the logs, captures, traces, commands, committed source
bundle, pending workflow diff and candidate ZIP. The requested archive is
`/home/agent/.local/share/kinmen/evidence/2eb15084-1c7a-4d8e-ac8c-3b9653b274e8/f265b0c6-db63-40bc-a61d-01dd6d58db73.tar.gz`.
Implementation, dispatch and publication are paused. On owner resume, review and
save the pending workflow and ZIP, then reconcile with current public main and
verify the candidate pins. On the manager's accepted revision the remaining
check is a visible native x64 Windows console running PowerShell 7.4 or later:

```powershell
./scaffolding/examples/vulkan_generated_draw/check_transitions.ps1 -ThreeQuarterOnly -Report windows-transitions/three-quarter
```

Retain the native run ID, three captures, granted sizes, pipeline.csv, runtime.csv,
process exits and successful post-resize present. Publication belongs to the manager.
