# Host 11 Win64 surface diagnostic

Host 11 received assignment 7de5d797-e106-4643-b502-ed8435633d63. The
producer's source.bundle for 415fb1c616225da5449bf7ff455daf90cde26fe5
over public prerequisite d5b5de138311d0f222e3c8b21c5d2a23cc76e523
was missing at handoff preparation. Progress receipt
6f09bc41-8847-4424-bf39-3e2f74ed5601 requested delivery. Neither the
team inbox search nor the advertised Tower Git refs exposed that commit.
The shared checkout was on main at 62323bbe with one preexisting commit
ahead of origin/main. No changes to that checkout.

## Measured on the prerequisite

The portable ZIP contains a diagnostic PE, SDL DLL, SDL license and Windows
instructions. Unzip, open cmd.exe in its directory and run preflight.exe.
The diagnostic is independently authored Tower using the prerequisite's
Vulkan declarations, physical-device selection and CPU row-copy checks.
See diagnostic-source, build-inputs.sha256, preflight-imports.txt and
host.txt for the exact inputs and environment. The PE targets
x86_64-w64-windows-gnu using the pinned Tower compiler, one compile job
and runtime-windows-x64.ll. LLVM 19 lld-link generated the console PE.
The Vulkan import library links the system vulkan-1.dll. Its definition
file is included. The original compiler-manager CPU fixture was unavailable
at the supplied base tree. The tested rendering oracle came from 3dd5f11f.

Official SDL3-devel-3.4.20-VC.zip came from the libsdl-org/SDL GitHub
release release-3.4.20. Its SHA-256 matched the release asset digest
1ec3009655ee37b1f73e52b3b120acc5afd8abaf9532f3303b1bf1dfe91b5969.
The x64 import library and DLL are the lib/x64 files from that archive.

Wine 8.0 ran the extracted ZIP's PE on a private 1280×800 Xvfb display
with Openbox. xwininfo observed the 384×240 client at (448,280) as
IsViewable. The guest queried the Windows Vulkan loader, enabled
VK_KHR_surface and VK_KHR_win32_surface, created the surface, queried
the physical device and destroyed its surface before its instance.
Both the original and extracted PE returned 0 with matching stdout.
diagnostic-client.xwd captures the unpainted diagnostic window only.

The guest selected NVIDIA Quadro RTX 6000, discrete, device 10de:1e78,
driver 615.71.10, UUID 26f60f6cead65faf0253a959b2e93a2d. The guest
exposed one physical device with the host NVIDIA ICD selected. Family 0
accepted the created surface. Present mode values returned were 2, 0 and
1000361000. This enumeration does not establish swapchain creation or
presentation in any mode. The CPU row marker passed at destination pitch
12 and invalid pitch 7, span 19 and source size 263 preserved all guards.
Wine USB startup messages and each failed compile attempt are retained.

## Open checks

Import the producer bundle's refs/heads/main and verify its exact commit
and prerequisite before porting. Still pending are the sample PE, completed
presentation and drawable pixel checks for each supported mode, resize,
decorations, desktop and exclusive mode negotiation/refusal, restore of
placement, minimize/resume, clean close and borrowed host instance/surface
exercise. Native Windows/WDDM, monitor scan-out, Draw integration and
performance remain unverified. No hardware timings were accepted.

The self-contained diagnostic-source/rebuild.sh accepts a fresh output
directory and four explicit input roots. It reproduced the ZIP's PE
byte for byte after regenerating both import libraries. Run with LLVM
19 tools on PATH and the Linux Tower compiler's LLVM 19 library available.
The complete import table records all direct dependencies. The upstream
archive URL is https://github.com/libsdl-org/SDL/releases/download/release-3.4.20/SDL3-devel-3.4.20-VC.zip.
