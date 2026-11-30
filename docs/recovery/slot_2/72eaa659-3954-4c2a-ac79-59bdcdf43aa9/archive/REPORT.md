# Win64 game window suspension on host 2

**Passed under Wine 8.0 on the physical RTX 3060.** The accepted launcher opened one decorated game window. After a resize to 511 × 293 and one focused V press, it suspended on minimize, restored with the same HWND, geometry, IMMEDIATE swapchain and CPU-reference pixels, and exited 0 from a second confirmed minimize. Native Windows/WDDM and physical display scanout remain unverified. No change to Tower rendering code was indicated.

## Driver calls across each action

Each triple counts cumulative successful driver-facing vkAcquireNextImageKHR, vkQueueSubmit and vkQueuePresentKHR calls. GFXReconstruct flushed packets on each write. The offline audit converted the capture prefix ending at each timestamped byte offset in live/marks. Whole-trace checks paired every acquisition, draw, submission, both fence waits and presentation by image, fence and queue. live/counts.tsv adds the cumulative wait count and includes request and acknowledgement boundaries.

| Action | Before issuing request | Stabilized start → end | Process CPU / sampled wall | Following observation |
| --- | --- | --- | --- | --- |
| Minimize, then restore | 229 / 229 / 229 | 234 / 234 / 234 → 234 / 234 / 234 | 0.01 s / 2.090 s | Restored HWND and 239 / 239 / 239 within 154 ms of starting the restore controller |
| Minimize, then close | 312 / 312 / 312 | 317 / 317 / 317 → 317 / 317 / 317 | 0.01 s / 2.094 s | 317 / 317 / 317 at exit, 218 ms from starting the close controller |

Five frames completed during each minimize transition. After each acknowledgement the observer allowed 550 ms to settle. The trace stayed at 295,916 and 396,981 bytes respectively during the two hidden samples. The game process used one system tick and zero user ticks in each sample at 100 Hz, roughly 0.5% of one logical CPU. Both endpoints had 33 threads, RSS 202,424 KiB and sampled high water 203,268 KiB. The process slept between work in the sampled state. No sustained busy loop or delayed second restore appeared. Wall times use host observation markers. Reading the Win32 state, X state and process counters takes a short interval after each marker. Response times include controller launch and polling.

## Window and device identity

- Game HWND 0x40050 (262224), Win32 PID 272, thread 276, SDL window ID 2. Openbox client 0xe00007 (14680071), Linux game PID 2011731, Wine server PID 2011610. Xtigervnc PID 45046 and Openbox PID 45055 on local display :91, 1440 × 900 at reported 60 Hz. The launcher timeout PID was 2011720, cmd.exe PID 2011727 and the X event observer PID 2011845.
- A separate Tower Win32 controller in the same private prefix used FindWindowA, GetWindowThreadProcessId, GetClientRect, ClientToScreen and IsIconic. It posted WM_SYSCOMMAND with SC_MINIMIZE or SC_RESTORE. It checked IsIconic again immediately before posting WM_CLOSE. Its source and PE are in commands/window_probe.tower and window_probe.exe. The controller did not share application code or issue Vulkan calls. Xdotool supplied the resize and one focused V down/up. xev observed the top-level X client. SDL logged the application's events via SDL_EVENT_LOGGING=2.
- Both hidden endpoint pairs reported IsIconic=1, Win32 client 0 × 0 at (−32000,−32000), X11 Iconic, _NET_WM_STATE_HIDDEN and IsUnMapped. X11 kept the saved 511 × 293 geometry. On restore, IsIconic returned 0, the client returned to (126,100), 511 × 293, with Normal state and the same (1,1,20,5) frame insets. Both visible observations used the same decorated window and graphics queue. The complete X sequence was unmap, map, unmap, destroy. SDL logged MINIMIZED, RESTORED, MINIMIZED, CLOSE_REQUESTED, QUIT, DESTROYED.
- The game reported SDL windows and VK_KHR_win32_surface. On this Wine host the underlying surface was Xlib. The selected GPU was the discrete NVIDIA GeForce RTX 3060, 10de:2504, UUID 4c279005-76da-6475-d3ee-6f88f8a0699a, NVIDIA 615.71.09, PCI 07:00.0. Graphics and presentation both used family 0. live/modules.maps and live/mapped.sha256 identify the loaded game, SDL, Wine, Vulkan, capture and driver binaries. Host 2 had a Ryzen 5 3600, 12 logical CPUs, 11.52-core cgroup quota. One game process ran this sequence once on the existing shared desktop.

## Presentation and retirement

| Creation | Extent | Swapchain | Effective mode | Successful frames |
| --- | --- | ---: | --- | ---: |
| Launch | 720 × 450 | 29 | FIFO | 88 |
| Resize | 511 × 293 | 38 | FIFO | 68 |
| V key | 511 × 293 | 47 | IMMEDIATE | 161 |

All 317 frames completed on device 22, surface 21 and queue 23. Chain 47 remained live through both minimizes and the restore. After the last present at call 5147, device idle succeeded at 5149, the fence retired at 5150, the three views at 5151–5153 and the swapchain at 5154. Device, surface and instance retired at 5161–5163. All 634 frame fence waits succeeded. Their count held at 634 through hidden close. The game reached exit without waiting for a missing submission. The driver also advertised numeric mode 1000361000, which this converter reports without a name. The tested mode transitions use the two named core modes.

The 720 × 450 launch control and all three 511 × 293 visible captures passed a byte comparison against the accepted Tower cpu_rgb oracle linked with the same pixel function as the shader. The restored visible client matched all 149,723 RGB pixels. Its raw RGB SHA-256 was 9993a12dd43a35e70f9760953be246468ef270a0f5c00cf659a27fafad92bd9a. The restored PNG also matched the earlier accepted resized PNG byte for byte. GFXReconstruct extracted both shader modules from the live trace and their hashes matched the package.

## Inputs and repeatability

Both upstream archives and the three required dbfd64df members passed manifest checks. All 139 files listed in the accepted kit passed its manifest. The source bundle tip is b2c2fb4329784cfd29675e4273ccd9523b4d76a6, with build source 0496641914a6af19a6b7ec4ad79e298bcab8516c above public a580e70af42e67d5309c4121737fa9e21652a9dd. All 41 closure entries matched the source ref. A fresh one-job cross-build with LLVM 19 and the supplied SDK reproduced the shipping AMD64 executable byte for byte. The live run used the original ZIP extraction. See closure.tsv, closure.sha256, rebuild.log and identities.sha256.

| Artifact | SHA-256 |
| --- | --- |
| Accepted source.bundle | 4f8f3ea07685ef31979833ef01bb42624a3809399fb543680c1a34db2762119d |
| Game window Tower source | 01c5ae8ee52abac971046cec8a01797bfbf5c2b055cbe92c946cc8c043aab45c |
| tower-live-v-win64.zip | 37803be73233a8791720f00a154ff945c389f0ac42c6e9685fe92b87ed93a1b9 |
| Shipping and rebuilt PE | be3ed9ba1d516c57e4e1f6a4f37f719c661541127f1e558b8c46c62ee54b27f5 |
| Independent controller PE | c6904db0ec2e5b23bcdf40d65adde7d73f66436f00e39edc58b7ef21c3dd4c13 |
| live/window.gfxr | ab22d5f111dcf218927e06af6d70a2bfe0b89900bcea8142bc44b8112b46df0e |
| Initial PNG | 3c13566efad8ec732161efb257fc0184464cff8ac9e00ade0976c84770b5a5a8 |
| Resized, switched and restored PNGs | 7182873c29bca8cb1f5b32626d9473a4021aeba39aa1521c0447bf51ecbd496e |

The dbfd64df Linux report observed stable hidden counts on its RTX 3090/Openbox and advancing presents after its Sway minimize request. The prior 8e36aceb Win64 capture exercised fullscreen/windowed transitions. Its offline audit passed again here. This run independently confirmed true iconification of the Win64 window before taking idle samples and before close. The retained 2 × 2 RGBA8 CPU layout fixture files match their kit digests in source-verify.log. The live pixel comparison used the shader's full-size RGB oracle. No new measurements were taken on Wayland, macOS or other backends.

## Replay

On the authorized host 2 desktop, unpack this packet in a fresh directory as follows. Set PACKET to this archive's absolute path. The private tool setup expects the Debian Bookworm package versions in kit/probe/debs.sha256. The same-slot live steps use the existing Xauthority, GPU and display. For a trace-only audit, equivalent GFXReconstruct 0.9.18, jq and Netpbm tools plus the extracted accepted kit, ZIP and oracle suffice. The checks below use the pinned host tools.

~~~sh
export W="$PWD"
mkdir evidence
tar -xf "$PACKET" -C evidence
(cd evidence && sha256sum --quiet -c SHA256SUMS)
bash evidence/commands/prepare.sh
bash evidence/commands/audit.sh live
bash evidence/commands/build-probe.sh
timeout -k 5 135 bash evidence/commands/observe.sh replay
bash evidence/commands/audit.sh replay
~~~

command.log records the shell-escaped invocation of the actual CMD entry. The guard was timeout -k 2 115 with a second in-game cap of --frames 9000. The CMD entry expanded to the following command.

~~~cmd
tower_vulkan_window.exe --shaders triangle.spv 856 3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7 color.spv 532 a0ab209b07aea7bf3569695e5d017a6814f26bbba7c16d191749c1d4bf12b0ad --frames 9000
~~~

Wine used a private 64-bit prefix with WINEDEBUG=fixme-all,+debugstr for the game, the NVIDIA ICD, VK_LAYER_LUNARG_gfxreconstruct and GFXRECON_CAPTURE_FILE_FLUSH=true. The trace is from the host side of Wine's Vulkan translation. Tests cover this hardware path and a composed TigerVNC client image. CPU measurements describe the two instrumented idle samples only. Additional validation layers, sanitizers, throughput benchmarking and physical output were outside this qualification.

The private prefix's first initialization logged OLE and missing 32-bit rundll32 diagnostics. It completed and the subsequent 64-bit launcher and game succeeded. Controller development had three compile errors before the final binary built (hex literal syntax, chained else-if and isize). The first source-export attempt used an untracked directory as its Git archive working directory and failed before producing source. Export from the worktree root succeeded. These diagnostics concern test setup. The shipping application ran once, unmodified. No rendering fix or repository publication was required for this worker report.
