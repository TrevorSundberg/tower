# Win32 live transitions, host 12

Implementation 87aa142a plus its journal receipt on public b1781a2e.
See revisions.txt for full commit IDs. source.bundle carries local main;
source.patch carries the same range against its public parent.

**Native signoff pending.** Host 12 is Debian Linux x64. Only the manager
can publish and dispatch the prepared workflow on the existing Windows
runner. After integrating the review, run
`gh workflow run windows_transitions.yml --ref main` in Tower. Retain the
run SHA, URL, exit statuses and artifact ID/digest. The six raw native
observations, actual loaded DLLs, adapter, driver and paired game extents
are in the windows-swiftshader-window-transitions artifact. Failure produces
failure.txt and phase/child streams. A missing input desktop, failure to
hold foreground, wrong dimensions, stuck compositor pixels and inability
to close all fail the check. The sample does not request exclusive mode.
Neither Wine nor SwiftShader qualifies physical scanout or vendor hardware.

The sealed archive SHA-256 is in input-hashes.txt. The unchanged 9a370c5a
app uses ordinary run_window_frames, --adapter 0 --frames 12000, and
receives WM_CLOSE after the last phase. Prior authoritative native capture
evidence is run 46278750338 job 141395907179, artifact 15316884566,
SHA-256 d0a9921933540186f682c267b749f2e666f1cd3eb6d74116dad06aece1d9d18e.
Those generated frames were not run again. readback_oracle.tower then
readback_rows.tower from public 3dd5f11f matched the historical source
digests in raw/cpu-fixture-hashes.txt.

**Measured local replay.** raw/merged.probe records each sample and
raw/merged.stdout the sealed app. raw/merged.stderr includes the actual
loaded Windows modules under Wine. PID 436 and HWND 0x9004a were stable.
Decorated style 0x16cf0000 at client (152,159) 720x450 resized to (80,90)
511x293. B gave 0x96cf0000 with no non-client area at the same placement;
B restored 0x16cf0000. Alt+Enter gave 0x96020000, window and client
(0,0) 1024x768 matching the monitor. Alt+Enter restored (80,90) 511x293
and the exact decorated style and outer rectangle. Every phase showed a
new background color and the white castle tile boundary. Vulkan reported
matching extents, with the windowed B steps retaining the existing chain.
Both exits were zero. raw/merged-drawables.stdout pairs the measurements.

The selected ICD was the pinned Win64 SwiftShader Device (Subzero), CPU
1ae0:c0de, driver ID 10, UUID 53776966745368616465725555494400, graphics
and present family 0. Wine 8 reported console protocol 0, SM_REMOTESESSION
0 on a 1024x768 Xvnc/Openbox desktop. Debian Wine did not use the Windows
environment-only manifest successfully. Adding the pinned manifest to
HKLM/Software/Khronos/Vulkan/Drivers **in the disposable Wine prefix** let
the PE loader enumerate it. There are no registry edits in the Windows job.
The CI uses the original stage_swiftshader.ps1 and process-local selection.

**Validation.** Rebuilt per docs/live_window_vsync.md, cmp identical to the
shipped probe, verified the bootstrap manifest, checked the workflow with
actionlint and parsed/exercised the unsupported platform path in PowerShell
7.4.13. The Wine PE checker and Linux LLVM 19 address-sanitized report
checker accepted all real receipts and rejected each edited report. Files
merged-pe-* and merged-asan-* contain the raw outcomes. Each negative
started from the same successful app/probe transcripts. The extent
control changed fullscreen width 1024 to 1023. The mode control replaced
the B effective mode 1 with 0. The driver control replaced driver ID 10
with 4. The cap control appended presented_frames=12000. The close control
removed posted WM_CLOSE. The separate stall control actually stopped the
live game after first present. It failed after ten seconds on bf9f20;
the test resumed and normally closed the game. No Windows ASan runtime or
source-level Tower UBSan was available. No new threads or shared-memory
worker interface are involved.

**Replay environment.** Local installation and command paths are in
replay-tools. LLVM, clang and LLD 19.1.7, Debian MinGW-w64 10.0.0
import libraries and GCC 12-posix. The clean checked bootstrap used one
compiler job. Xvnc :183 with 24-bit color and Openbox ran one game and
one observer at a time. Linux timing used a warm filesystem cache with
GNU time -v, one EPYC 7282, 32 logical CPUs, quota 15.36. The final
sample measured game wall/CPU/peak RSS 11.33 s / 2.77 s / 148616 KiB
and probe 9.55 s / 0.17 s / 16452 KiB. This includes startup, Wine
and deliberate waits for animation. There is no hardware timing claim.

Initial shared checkout pull stopped on an existing dirty readback_v1.md
and seven unpublished commits. Work used a clean separate clone on main.
No external write, CI dispatch, Pages change or generated-capture rerun.
