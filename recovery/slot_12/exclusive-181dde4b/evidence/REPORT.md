# Worker handoff for exclusive Win32 timing

Assignment 181dde4b-042a-407e-be5c-d466eaeb7f40, rendering host 12. Local main
4efed449a8b94506a9da0f6d04c14b88975f2e78 is one commit on public
da8c47445d4da12065a1054c3421cc991446c00c. The shared checkout's initial
pull stopped on its pre-existing dirty readback document. Its edits and seven
unpublished commits were preserved. A clean separate clone of main was used.
The post-commit pull/rebase was up to date and rebuilding the frozen probe
matched the checked-in PE byte for byte. Source.bundle requires da8c4744.
The bundle verified in both clones. Source.patch contains the same commit,
including the binary delta. Input hashes and the journal are in the packet
and commit respectively.

## Windows status and public route

The worker has Linux/Wine and a read-only remote. Native Windows exclusive
results require the rendering manager's publication to main. The changed
windows_transitions.yml inputs trigger its ordinary windows-2022 job with the
game, observer, SDL DLL, Vulkan loader and SwiftShader ICD pinned. An authorized
operator can also run the following on an isolated leased x64 Windows desktop
from the checked-out revision, using PowerShell 7.4+.

    ./scaffolding/examples/vulkan_generated_draw/check_transitions.ps1 -Report windows-transitions

The job runs the six desktop phases first. It asks Win32 and SDL what the
selected display supports, tests the verified-unoffered 1×1 at 60/1, launches
the exact chosen supported request, and verifies same-window return and close
while exclusive. All game and probe processes have deadlines. Every phase
reads the native display device, observes a foreground changing castle, and
requires a matching SDL mode and created swapchain. The finalizer checks the
original mode after process retirement and applies the original device snapshot
if needed. Intervention fails the test. Inspect the CI artifact, including
modes, command, runtime DLL CSV, app and probe streams, after-close, negative
control, drawables, cleanup and its independent verification. Record the new
run/job/artifact IDs and digest. The previous Windows run and artifact API
records are in raw/prior-native-*.json; their native receipt covers desktop
transitions only. No native Windows exclusive artifact or hosted publication
is claimed in this packet.

## Observations reproduced locally

The sealed app used SwiftShader Device (Subzero), CPU, driver ID 10, version
20971520, UUID 53776966745368616465725555494400, graphics and present family 0,
Win32 surface, format 44, FIFO and live castle colors bf9f20 and 2060df.

* raw/plan/final.stdout, raw/final and raw/negative show the TigerVNC/Openbox
  run. Thirteen distinct resolutions at 60/1 were advertised. HWND 0x100022
  kept foreground through 800×600 exclusive, 720×450 decorated and 800×600
  exclusive. Native mode was respectively 800×600, 1024×768 and 800×600 at
  60 Hz. Both native reads after close/cleanup returned 1024×768 at 60 Hz.
  SDL granted modes 3, 0, 3 and its exact timing and extents passed.
* raw/single/dummy-plan.stdout and raw/single-roundtrip show one resolution and
  rate on a private Xorg dummy display, 1024×768 at SDL 64/1. Raw native
  enumeration includes multiple bpp rows. Window 0x90050 displayed new pixels
  through all three phases. Native timing stayed 1024×768 at 64 Hz, including
  after close. Both the request and grant were the desktop timing.
* Both negative launches exited 1 with the exact stdout line
  "requested exclusive resolution and refresh unavailable". Both post-rejection
  native reads matched the baseline. raw/repair shows the separate forced
  mismatch, failed verdict, successful dynamic repair and independent Win32
  and RandR restoration. No physical scanout, vendor GPU performance or
  VK_EXT_full_screen_exclusive acquisition was measured.
* raw/before and raw/desktop are same-host previous/current observer runs with
  the sealed app, warm filesystem, Wine 8, 1024×768, one game at a time, one
  observer and the same six desktop phases. EPYC 7282, 32 logical CPUs, quota
  15.36. GNU time wall seconds / total CPU seconds / peak RSS KiB were
  11.97/2.75/148744 then 11.15/2.58/148192 for the app and 9.55/0.18/16284
  then 9.49/0.21/21284 for the probes. The new probe imports SDL. The shorter
  exclusive 800×600 check measured 6.83/2.48/144852 and 4.86/0.21/21796.
  Raw *.time files also retain faults and context switches. These are harness
  samples including deliberate waits. There is no hardware performance claim.

## Commands, controls and pilots

The public Linux build is in docs/live_window_vsync.md in the commit. The local
environment and exact build command are in tools/env and tools/build. Verified
prerequisites included the checked-in bootstrap, LLVM/LLD 19.1.7, MinGW GNU
Win64 libraries and SDL 3.4.20 VC's SDL3.lib. We used a private 64-bit Debian
Wine 8 prefix on :187, Openbox and the pinned SwiftShader manifest registered
in that prefix's HKLM Vulkan Drivers key. The case working directory holds
display-plan.bin and the raw streams. The package working directory contains
the sealed app, its pinned DLLs and the observer. Local command sequence
(executable paths shown by basename) was:

    window_probe.exe --plan
    tower_vulkan_window.exe --adapter 0 --frames 12000 --exclusive W H N D
    window_probe.exe --exclusive GAME_PID
    window_probe.exe --after
    window_probe.exe --check-exclusive
    window_probe.exe --cleanup
    tower_vulkan_window.exe --adapter 0 --frames 3 --exclusive 1 1 60 1
    window_probe.exe --after

The probe and app ran concurrently and the app was reaped before --after. The
negative control ran last locally and runs first in Windows CI. Raw stderr
includes expected failures from Wine's ancillary Vulkan discovery. The actual
successful process has mapped native DLL records and selected SwiftShader in
its own stdout. The local ZIP, individual libraries and SDL import library
are identified in inputs.sha256.

The failed pilots in raw/exclusive and raw/roundtrip exposed the short
DEVMODE driver prefix, unspecified members and stale process-local Wine
settings. They are preserved as failures. The first Wine launch also needed
the disposable Debian wineserver launcher pointed at its local wineserver64.
TigerVNC denied RRDeleteOutputMode with BadAccess. The Xvfb attempt in raw/single
reported native 0 Hz and SDL 0/0, so no exact timing was qualified there.
The private Xorg dummy configuration that exposed one usable timing is in
tools/dummy.conf. Its unchanged before/after RandR records are in raw/single.

Actionlint passed. The native PowerShell script parsed under 7.4.13 and
failed as expected at its Linux guard. The Win64 report checker and Linux
LLVM 19 ASan checker accepted real measurements and rejected edits to SDL
refresh, exclusive mode, extent, WM_CLOSE and driver ID. See raw/control-*,
raw/report-controls.txt, the link map and tools/asan-build. The Windows ABI
and display functions themselves did not run under ASan. Source-level UBSan
and a native Windows sanitizer run remain open. The observer adds no threads.
