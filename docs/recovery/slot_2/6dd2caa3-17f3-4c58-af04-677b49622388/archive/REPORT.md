# WebGPU window density qualification, host 2

**The stock per-draw-color window passed backing-texture qualification at
1×, 1.5× and 2×.** Both colors matched the independently compiled Tower CPU
shader at every texel. The live CDP 1.5× transition produced a reproducible
compositor difference. Launching Chromium at 1.5× produced an exact canvas
crop. The sealed application and shared presentation boundary required no
change. There is no new application commit, performance comparison or push.

## Frozen input

The producer receipt for assignment 11d4c2fc-234f-4ba5-962a-be06672c8a97
declared a 3,889,237-byte archive with SHA-256
4de2914ef0019b7d045dd02c05743c3b0f2695fbe8ba792c7acd85d0f80b4a08.
The receipt's member map was empty. All 363 entries in its internal manifest
passed. The site in three-regions.zip matched the Git directory recursively,
including both SPIR-V/WGSL pairs and all ten listed file checksums. The ZIP
SHA-256 is 5b70a8471d94734e0a133a426b0ff7de3b6c9f8e5908629d52686a36b8ebe57f.
The unmodified bounded source.bundle requires
a580e70af42e67d5309c4121737fa9e21652a9dd and restores
48c5485b63c36812f9cdad4bc99e5a3289a6d7c5 (tree
ddad522c3d239dbf8d0261e177972f2ccea41fcd). Bundle SHA-256 is
e3ba0b4bbfdb141144692732b13309fa93c78b5c40d8c2e037c25916dc81f13b.
The assignment identifies manager revision f6967b9e. It was absent from
the packet, local objects and advertised Tower refs; the GitHub commit lookup
returned 422. The independently verified source identity here is the worker
commit and exact ZIP.

The earlier guarded 2×2 fixture files are absent from the named public base.
We fetched 3dd5f11fabb4b08cce2a12f2ef8109a277b35380 from the authorized
Tower origin and compared both Git blobs to the approved input. Their
SHA-256s and original guard results are in inputs/oracles/legacy. The retained
result uses RGBA 17/34/51/255, CPU pitch 12, and records short-pitch,
short-span and short-source rejection. Its hardware results belong to the
earlier job. For this window, the CPU shader and host oracle were freshly
compiled with the sealed producer driver. Both 1× selectable sizes and colors
matched the producer's prior GPU and CPU RGB exactly. The separate coordinate
checker verified every RGB reference used at all nine distinct extents.

## Browser and geometry

Chromium 156.0.8078.108 was visible on Openbox/X11, in an isolated
2400×1760 TigerVNC virtual screen. Dawn reported a discrete NVIDIA GeForce
RTX 3060, Ampere, 10de:2504, Vulkan, NVIDIA 615.71.09, fallback false.
The physical device was at 0000:07:00.0; nvidia-smi reported its display
inactive. Host 2 is an AMD Ryzen 5 3600, 6 cores / 12 threads. One browser
ran at a time. host.txt records scheduling limits. We used the producer's
Vulkan/ANGLE flags, unsafe WebGPU and developer features, ignore-gpu-blocklist,
disable-vulkan-surface and the NVIDIA ICD. Each flags.txt records all options;
each gpu.json records Chromium's system view. This is an RGBA8unorm, opaque,
sRGB canvas. All scale settings were Chromium overrides on one X11 screen.

| Launch DPR | Native window (px) | Window viewport (CSS) | CDP window surface (px) | 511×293 CSS texture | 720×450 CSS texture | Full viewport (CSS) | Full texture and CDP surface (px) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 1060×820 | 1052×673 | 1052×673 | 511×293 | 720×450 | 2400×1704 | 2400×1704 |
| 1.5 | 1590×1230 | 1052×673 | 1578×1010 | 767×440 | 1080×675 | 1600×1118 | 2400×1677 |
| 2 | 2120×1640 | 1052×673 | 2104×1346 | 1022×586 | 1440×900 | 1200×824 | 2400×1648 |

Each process used --force-device-scale-factor equal to its launch DPR.
On each 1× launch, Emulation.setDeviceMetricsOverride with width/height 0,
mobile false, requested 1.5 then 2 on the same live page, followed by
clearDeviceMetricsOverride restoring 1. The CSS canvas stayed 511×293.
At each transition the paused application automatically submitted at the new
dimensions before the next selection. run.jsonl records this observation
separately. Native XTest pointer input activated the stock Fullscreen button,
with trusted event and active user gesture observed. The window manager
confirmed the 2400×1760 fullscreen state. Native Escape restored the exact
original window geometry and both pixel patterns at every launch DPR.

## Pixel and lifetime results

The expected width and height are the nearest integer to CSS extent times DPR,
with positive half-pixels rounded up. The app's canvas attributes and actual
GPUTexture.width/height agreed on every recorded frame. The shader uses integer
top-left pixel coordinates. Left of the diagonal is RGB (20,100,180), the
diagonal is (255,255,224), and the right side is (225,84,40) or (24,170,90).
The CPU generator executed the actual Tower function with packed words 2643169
and 5941784. The independent Tower coordinate checker also validated its output.
The test awaited the active queue before capturing the CDP PNG. In the
diagnostic run a copy of the same drawable was submitted after the draw
in the same frame, using COPY_SRC and 256-byte-aligned rows. All 36
readbacks (37,525,960 texels) had exact RGB and alpha 255.

Of 108 CDP captures, 102 matched the expected canvas crop exactly. The six
exceptions were the two colors at live 1.5× in each of the plain, observed
and copy-enabled processes. The PNG was 1578×1010 and the CSS canvas started
at (32,175), placing the physical top at 262.5. At rounded origin (48,263),
2,508 of 337,480 pixels differed per color. Maximum channel delta was 234.
Using row 262 still left 1,742 differences. Both 767×440 diagnostic textures
were exact, including that edge. With launch DPR 1.5 the CSS top was
174.6666717529297, mapping to row 262 and producing zero screenshot
differences. No screenshot scaling or interpolation was applied by the
checker. This localizes the observed discrepancy to browser composition or
capture after the verified texture. It does not identify a Chromium filter.

The 36 plain page PNGs and six plain desktop PNGs were byte-identical to
their respective counterparts in both other modes. The plain run installed
no init script and sampled drawable size in the app's RAF turn. The passive
observer recorded the texture actually acquired by the app. Both stock
configurations used RENDER_ATTACHMENT (16). Only the diagnostic added
COPY_SRC (17 total). pixels.tsv contains the counts for every image.
All 1× restored and reattached images, and the 1× live return, reproduced
the retained color oracles. All fullscreen CDP crops matched at every scale.

X11 root screenshots include Chromium's unsupported-flag banner and temporary
fullscreen Escape prompt. Fullscreen green root crops differed at 35,776,
65,159 and 103,164 pixels at 1×, 1.5× and 2× respectively. At 1.5× the
content starts at physical row 84 and the root exposes 1,676 of the 1,677
texture rows. The comparison uses only the visible rows. Restored green root
crops matched exactly at all scales. desktop.txt records the crop origins,
visible geometry and counts. Physical scanout was unavailable.

Each observed initial page used one pipeline for both colors, across resize,
fullscreen and restore. The wrong binding under a validation scope produced
GPUValidationError on the application's actual pipeline, expected binding 0
and minimum size 4. On the plain path the stock device separately rejected
a zero-usage buffer. The page's nonpersisted pagehide handler completed its
queue, unconfigured the canvas, destroyed the uniform, then destroyed its
device. The harness observed unconfiguration in all modes. Re-importing the
sealed page module reopened the same DOM canvas with a fresh device and
pipeline. Both colors passed again and the second close released the canvas.
This exercised the real cleanup handler with a synthetic lifecycle event.
Browser process death, hardware hotplug and device loss were untested.

## Failed and unsupported runs

The separate default-options probe returned a null WebGPU adapter on secure
loopback, drew no frame and exited 1. Its GL system view reported Mesa
llvmpipe. It supplied no qualifying GPU result. Two early native Return
attempts left the window unchanged (with and without CDP attached). A CDP
click activated DOM fullscreen but left the window manager in windowed mode.
Those attempts are in attempts/. A detached native pointer click exercised
the complete fullscreen transition. An initial Xvnc start failed on the
length of its socket pathname. A relative private socket succeeded. The
2560×1600 predefined mode was unavailable; registering 2400×1760 with
RandR succeeded. The first full matrix used an after-capture size probe on
the plain page and reattached a simple presenter. The final matrix moved
the probe before capture and reattached the complete application. Earlier
measurements remain under attempts/.

No sample bug was reproduced. The application was served unchanged, with no
driver or shader rebuild needed for the GPU run. No runtime performance or
sanitizer claim arises from this qualification. Physical panel density,
OS-managed scale changes, moving between monitors, native Wayland, other
drivers and browser implementations remain open. This run used no Draw
assets, additional rented GPU, CI, remote push or deployment.
