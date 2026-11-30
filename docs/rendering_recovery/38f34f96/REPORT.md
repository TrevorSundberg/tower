# Live VSync — host 4

**Linux GPU acceptance passed.** One decorated SDL3 X11 window on the
GeForce RTX 3060 Laptop GPU (driver 615.71.09) presented FIFO → IMMEDIATE
→ FIFO at 720×450. GFXReconstruct recorded the actual
VkSwapchainCreateInfoKHR.presentMode and the successful vkQueuePresentKHR
for each generation. The same surface, device and queue survived. The
original launch-only executable ignored V in the same test environment.

| Case | Result |
| --- | --- |
| Decorated, RTX, TigerVNC + Openbox | 8 generations, 146 successful presents. Resized to 511×293, entered 1280×800 fullscreen, switched there, and restored the resized decorated client. |
| Borderless, same RTX desktop | 8 generations, 150 successful presents. Zero frame insets before and after fullscreen. |
| Exclusive, same RTX desktop, layers off | Launched with FIFO latest ready (1000361000), then FIFO then IMMEDIATE at 1280×800 60/1. Returned to decorated 720×450 and re-entered exclusive IMMEDIATE. |
| Original binary, same RTX desktop | One FIFO generation, 46 successful traced presentations across V. Original and successor both accepted latest-ready startup and refused unavailable MAILBOX startup with exit 1. |
| SDL Wayland, Mesa 22.3.6 llvmpipe, Sway headless/Pixman | Surface offered MAILBOX and FIFO. A V hold refused IMMEDIATE once, followed by 68 successful presents on the same FIFO chain. 100 total. |
| Display-free Tower recording | Repeat and key-up ignored, refused IMMEDIATE preserved the FIFO handle, acquisition retried it, and a failed list query propagated the error. |

For both RTX switching traces, queue 5 handled submissions and presents.
The idle/fence/views/swapchain release sequence passed across 16 generations.
The offline check rebuilt the results from the raw GFXReconstruct captures.
All 25 saved client images across the five cases matched the retained Tower
pixel oracle. The stages extracted from the four completed traces matched
the shipped SPIR-V. Physical scanout, vblank latency and visible tearing
remain unmeasured.

**Revisions.** The private input bundle required an unavailable cf554cf2.
Every required archive member passed its checksum and the packaged closure
matched all 39 documented Git blob IDs. The isolated reconstruction on
a580e70a is 6d84c61a. Runtime 5a5e1f6f changes two production Tower files
and adds the recording and operator guide. The journal tip is 9e44cd22.
COMMITS lists full IDs and parents. live-vsync.patch is the bounded
full-index change against the a031354d blobs. Applying it to a fresh
6d84c61a index reproduced the runtime commit's tree. The source bundle
requires public a580e70af42e67d5309c4121737fa9e21652a9dd. Import its main
ref into a separate local checkout for reproduction.

**Run the sample.** Extract tower-window-linux-x64.tar.gz, enter
`Tower shaders`, and run `./open_fragment` or `./open`. Focus the
window and press V. Alt+Enter switches fullscreen. RUN.md covers modes,
launch arguments and dependencies. The clean window-only rebuild using
the packaged compiler and LLVM 19 reproduced the executable byte for
byte. From the extracted package directory:

```sh
export PATH=/usr/lib/llvm-19/bin:$PATH
sha256sum --quiet -c SHA256SUMS
./rebuild_window
sha256sum --quiet -c SHA256SUMS
./check_vsync
./open_fragment --frames 120
```

**Evidence replay.** On Linux x86-64 with Bash, jq, ripgrep, Netpbm and
GFXReconstruct 0.9.18 on PATH, run the following in the evidence directory:

```sh
sha256sum --quiet -c SHA256SUMS
bash verify.sh
```

The four completed .gfxr files, converted calls, GPU module bytes, per-chain
retirement receipts, game logs, X11 geometry/WM properties, Wayland compositor
trees and screenshots are under baseline/, decorated/, borderless/ and
wayland/. exclusive/ retains the layer-free extension run. Raw comparisons
and failures are retained by name. Perf samples and ltrace calls are under
perf/. JOURNAL.md describes measured times and limitations. san/ includes
instrumentation receipts, link maps, leaks, unsuccessful TSan runs and the
completed software TSan run. The old X11 validation/capture layers warned
about the latest-ready device extension on both executables. ASan address
checks passed. LeakSanitizer reported 27920 bytes after five generations for
both binaries, with allocation callers mapped to NVIDIA glcore. GPU TSan
did not complete. Virtual keyboard creation with V already depressed crashed
in the supplied SDL/xkbcommon on both binaries. early-key-control/ contains
the debugger stacks. Waiting for Wayland keyboard initialization allowed
the successful repeat/refusal run.

**Host replay layout.** commands/env describes the private prefix. Set
VSYNC_ROOT to an absolute scratch directory, extract the verified producer
package under build/, keep its original window as orig/window, and place
a checkout of the source bundle's main at source/. Copy oracle/ to
orig/e/fixtures and commands/vk_layer_settings.txt to orig/e/. Extract
this packet's package under build/ for candidate runs. The SDK package
digests are in debs.sha256. This host used an unprivileged Debian bookworm
prefix and symlinks for the installed Scrt1.o, libc.so.6 and libatomic.so.1.
On an ordinary desktop with system libraries, use the package directly.
The private desktop used a free display :137, a freshly generated xauth
cookie, Xtigervnc 1280x800x24 (local Unix socket, TCP disabled) and Openbox.
commands/{x11,exclusive,bench,fixture,sanitize-build,sanitize-run}.sh retain
the invocations. The baseline, decorated and borderless cases used
`bash commands/x11.sh baseline`, `bash commands/x11.sh decorated` and
`bash commands/x11.sh borderless --undecorated`. Use VSYNC_ENV to point to
commands/env. The Wayland case used a private Sway 1.7 session with
commands/sway.conf and commands/wayland-env, the lavapipe ICD pointing to
the private Mesa DSO, and commands/wayland.sh. Both private desktops exited.
