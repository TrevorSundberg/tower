# Win64 per-draw fragment qualification on host 11

**Passed under Wine 8.0 on the physical Quadro RTX 6000.** Assignment
b9c95e4b-0393-4af2-b79b-fd93b0d08782 used one packaged Windows process,
two shader stages and one pipeline layout for 640 presentations. Every RGB8
triplet matched at the initial size, after resizing, in desktop fullscreen
and after restoring. The uploaded unit is the evidence tarball. The runnable
distribution inside it is tower-push-win64.zip, 58,730,845 bytes, SHA-256
a248222ea07eea27b25bce7583bc77adf30747a6a0aa97782e06c8d5cc13585b.

## What ran

The executable is AMD64 PE/COFF with Tower's ordinary Win64 mainCRTStartup
and the __getmainargs entry in tower_vulkan_window_win64.tower. SDL reported
windows and VK_KHR_win32_surface. Wine translated this to Linux Xlib WSI
on the assigned 1440×900 X11 desktop. Device 0 is NVIDIA Quadro RTX 6000,
UUID 26f60f6cead65faf0253a959b2e93a2d, PCI 0000:89:00.0, driver 615.71.10.
The device advertised Vulkan 1.4.351, the window requested Vulkan 1.3,
and the shader targets Vulkan 1.1. Graphics and present family were both 0.
Wine-host GFXReconstruct 0.9.18 recorded FIFO B8G8R8A8_UNORM and three
images per swapchain. The Khronos validation and capture layers were mapped
into the PE process. Both completed captures have empty stderr and no
validation diagnostic in stdout. Driver scanout, output alpha, native Windows
WDDM, macOS, WebGPU and GPU-only timings remain unmeasured here.

| Phase | Drawable | Present returns VK_SUCCESS | Pipeline | Chain |
| --- | --- | ---: | ---: | ---: |
| Initial | 720×450 | 112 | 37 | 29 |
| Resized | 511×293 | 92 | 46 | 38 |
| Alt+Enter fullscreen | 1440×900 | 83 | 55 | 47 |
| Alt+Enter restored | 511×293 | 353 | 64 | 56 |

Trace IDs 26 and 27 are the sole vertex and fragment modules. All four
pipelines used those modules at main and layout 28. Its only range is four
bytes at offset 0, fragment stage mask 16, with zero descriptor set layouts.
For every frame the capture records graphics bind, push, draw(3,1,0,0),
queue submit and successful present in order. The buffer was 25 and the
queue was 23. The retained Tower decoder read the actual pointed-to bytes
from each decompressed call. Bytes e1 54 28 00 and 18 aa 5a 00 alternated
each 90 completed frames. Each pipeline saw both values. The raw file,
decoded records with call indices, per-frame pipeline associations and
contiguous run counts are in trace/push*. The run includes 1,280 successful
fence waits, four successful device-idle calls, destruction of all pipelines,
chains, layout and shader modules, device, surface and instance, and exit 0.

The window returned to client origin (125,105), its previous extents and WM
state. Eight top-to-bottom framebuffer crops in pixels/ contain both colors
for every phase. Each PNG and raw RGB file represents the whole drawable.
Every pair passed the independent Tower row checker. For x < y the bytes
were (20,100,180), on x == y (255,255,224), and for x > y (225,84,40) and
(24,170,90). verify/cpu executes the separately linked Tower pixel function
from the accepted push source. Its complete output for all eight captures
matched, including a fresh fullscreen reference. Each image also matched
7595ed75's corresponding static Wine capture and CPU reference. At 720×450
and 511×293 it additionally matched 8b288e80's CPU, native Linux client and
desktop RGB captures from the RTX 3090. That Linux run had 300 presentations.
Its input did not include a 1440×900 native Linux push capture.

## Source and binary identity

Input sizes and SHA-256 matched the three producer receipts and every listed
member before use. The two retained full evidence manifests and the original
Windows ZIP contents verified. On isolated main, the PE source baseline is
10a640a4794f4fb193695f97dd0def9f8bb56f0d from bb3ab970. All 48 baseline
depfile paths were checked against recorded hashes. The unchanged closure
reproduced stock PE e6bf7bec26d256c74960a6a74550eb81e1638c3e78fcbbd5682eff84ea9cb493.
The archived window-scaffolding.patch applied cleanly to the actual
pe-build-files.tar.gz sources. The normalized 48-entry depfile comparison
shows exactly two content changes. Integrated shared entry SHA-256 is
6382e9d57dec4b77aa8cfb6baf65a71a0880b9aac256b1a636a74f9e161c3af6.
Integrated window_pipeline.tower is
cbaec527a9bfa1bd3ade33deeef082f0432529bb301d89b20a7f6c8a91be7f71.
The CRT entry is still
3b48e05df9a84278a4c4cd845cd959d69a4d9d0a7654a1cbda6cf0f43e5d5b28.
Checks byte-compared all three files to the integration checkout. The
original patch, actual diff on the fullscreen-aware base, final source files,
all dependency hashes and linker depfile are included. The manager identifies
1b62f167 on 9946307d as the desktop adaptation with the separate Mac
push_color=false initializer. The worker built the Win64 closure above.
Neither manager revision was available as an object in the assigned checkout.

The source integration is e3340ae50a472d2842b13b46fadd587a0522a839.
sources/package-only.patch isolates the Win64 launcher, rebuild selector
and instructions for applying over a tree with the shared changes.
sources/integration.patch includes the exact source integration on the worker
baseline. The journal tip and bounded main bundle are in sources/.

The packaged candidate towerc SHA-256 is
9de6c3853aba129927d9cb594e610bf7562d624f2f40fbc6994ba6273e3da2f3.
Starting at a580e70a, the four Git bundles inside the nested Windows ZIP
plus compiler.bundle reconstructed a7d3db5df73ad5fc7784b69582c94fe00684d3f7.
Its only change since implementation 1ca69bf43e3fdc2688320f2bf6ce7f61657b95f2
is the journal. The compiler, adjacent complete resource tree, guest object,
SPIR-V tools from the Windows ZIP and the two packaged Linux host libraries
matched all 66 applicable recorded hashes. See build/candidate-required.sha256.
Compilation at jobs 1 and 4 used a cleared process environment, the package
wrapper, no network dependency and explicit target/stage/entry. All four
shader inputs passed spirv-val and reproduced their respective references.
The driver itself was reused from the accepted Linux build.

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| Packaged and bound vertex | 856 | 3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7 |
| Packaged and bound push fragment | 876 | 419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70 |
| Packaged and bound default fragment | 748 | bd6ae9e15a9023ba0b3c450c1bf8cc8b9a74b0b619a426f152d81215dd3fa58c |

Both pushed stage modules extracted from the actual trace matched the
corresponding device-bound Linux modules. The default control returned 120
successful presents with an empty layout range and zero pushes. Its full
original screenshot matched. The default bound bytes matched 7595ed75.
The patched PE is 470ba4942cd5bbeff55d66ef3eb0dc354b166927c87ca5bb3b7ac71b4328d98c.
The documented PE rebuild from the fresh Windows ZIP produced exactly those
bytes. The ZIP includes the containing closure and exact patch. It also
recompiled the three active shader stages after fresh extraction and still
passed its entire manifest.

## Launch and replay

In Windows Command Prompt, from the fully extracted Tower shader demo folder:

    "Open Shader.cmd" --frames 120
    "Open Shader.cmd" --push-colors 2643169 5941784 --frames 640

Omit the frame limit to leave the window open. Drag an edge to resize. Use
Alt+Enter twice for desktop fullscreen and restore. The extracted package
README.txt covers the editable sources. Rebuilding a shader requires x86-64
Linux, glibc 2.36+ and the enumerated Linux system libraries. The shipped
spirv-* tools and compiler are Linux ELF. recipe/WINDOW.md gives the tested
Linux x64 PE rebuild, including LLVM 19 llvm-dlltool and lld-link, pinned
bootstrap, MinGW CRT/GCC libraries, Win64 SDL3 and Vulkan import libraries.
A native Windows build toolchain was not part of this qualification.

For offline packet verification on x86-64 Linux provide Bash, coreutils,
Python's zipfile CLI, jq, Netpbm, GFXReconstruct 0.9.18 and the system
libraries for the bundled ELF tools. In the evidence directory run:

    bash check-packet.sh

The script verifies the complete evidence manifest, fresh extraction, shader
rebuilds, GPU capture extraction, push bytes, ordered frame/retirement checks
and the screenshots against the native CPU pixel oracle. For a fresh live
run, commands/env records host-11 paths. Set up a private working directory
with the input manifest's archives and the SDK/tools recorded there, or use
the PE and shaders from the ZIP. commands/observe.sh uses the private Wine
prefix, zlib1.dll, NVIDIA ICD, X11 desktop and host capture/validation
layers. It launches the actual batch from outside the package. The replay
script's fixed extent and observed adapter apply to the recorded host.

Seven invalid invocations returned 2 and printed usage before any frame
(missing color, non-digit, u32 overflow, negative, duplicate, direct PE
without a shader and unknown option). The initial harness used Wine cmd's
extra CALL command, which maps an inner nonzero batch status to 1. A
two-line control with exit /b 2 reproduced that behavior. Running the
batch through cmd /d /c directly preserved 2. Logs retain that first mismatch.
Both PE builds succeeded before the host's absent optional file utility
ended their first metadata inspection. llvm-readobj subsequently identified
the AMD64 executable. The independent PE rebuild also passed. Wine prefix
initialization logged the missing 32-bit rundll32 and wineusb service on
this Wine64 SDK. The completed PE runs used the documented private prefix.

## Measurements and limits

Host 11 has two Intel Xeon E5-2699 v4 CPUs, 44 physical cores / 88 threads
visible and a 10.56-CPU cgroup quota. The jobs-1 Win64 cross-build took
2.18 s stock and 2.25 s integrated. User/system CPU seconds were 1.97/.21
and 2.03/.22, with peak RSS 156132/156808 KiB. These are single warm-cache
build observations. The offline push shader at jobs 1/4 took .38/.46 s
and peaked at 71976/73796 KiB. build/package.log has CPU times and switches.

After pixel validation, the 120-frame process measurement used the same
Wine prefix and host display with capture and validation disabled, affinity
0–3, an existing wineserver, one warmup per mode and three fresh processes
each. Order alternated. The stock and new default used identical checked
SPIR-V and 720×450 input. checks/timing.tsv records all samples, voluntary
and involuntary switches. Median wall seconds / median user / median system /
largest measured RSS KiB were 3.35/.93/1.23/194676 stock,
3.35/.92/1.20/193732 new default and 3.39/.89/1.23/193892 per-draw.
Elapsed times include Wine startup, presentation, frame delay and teardown.
The raw capture records layout and GPU-object lifetimes. Private allocator
high-water marks and driver heap retention were not instrumented. The
Win64 link closure has no PE ASan, TSan or UBSan runtime. Linux-side
instrumentation results and limitations remain attributed to 8b288e80.

historical/ records the separate draw-tower-rgba8/v1 2×2 guarded fixture,
Tower base a580e70a and Draw C oracle 36f61b4b312e41846742985bab4884f99f2c62ed.
The fixture sources verified against Git commit 3dd5f11f and are absent at
a580e70a. Its original successful GPU pixel/fence and rejection evidence
has its own provenance. No new readback API, backend or native Windows
qualification was claimed for this shader integration. Publication belongs
to the rendering manager. No remote changes were made.
