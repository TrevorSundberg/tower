## Live VSync in the SDL3 Vulkan window

Host 4 reconstructed the 39 window source blobs from the 3de329a6 package
(SHA-256 e0a46faf1f448f8df88589593be10c54943bfd2a6c81d01562f0e5c80dd2e629)
on public a580e70a. Each blob matched the producer's window-inputs.git.
The original private build is a031354d with journal dfa8a01a. Its bundle
requires cf554cf2, absent here. The local reconstruction has parent a580e70a.

V keydown changes the game's selected mode only while a swapchain is live.
Repeat and key-up leave it alone. In a drawable frame the presenter queries
the physical device and surface before releasing a working chain. A missing
core mode restores the selection, reports the refusal, and leaves ordinary
resize and frame work eligible. A Vulkan query error fails the frame.
The synchronous rebuild consumes the verified mode once. Initial modes,
including FIFO latest ready, use the original feature checks. Suspension,
out-of-date retries, fence waits, device idle and destruction follow the
existing presenter. The device, queues and SDL window survive a switch.

Implementation 5a5e1f6f has the verified reconstruction 6d84c61a as
its immediate parent. The 3de329a6 executable ignored V and presented 46
frames on one FIFO chain. On the NVIDIA GeForce RTX 3060 Laptop GPU,
615.71.09, SDL 3.2.24 x11, TigerVNC 1.12 and Openbox 3.6.1, the candidate
completed 146 decorated and 150 borderless traced frames. Each process
had eight generations on surface 2, device 4 and queue 5. Both had the
same sequence of VkSwapchainCreateInfoKHR.presentMode values (2, 0, 2,
2, 2, 0, 0, 2). All acquires, waits, submits and presents succeeded.
Each generation waited idle, destroyed its fence and image views and then
destroyed the chain. Device destruction preceded surface destruction.
Both extracted stage modules matched the original package byte for byte.

Independent captures of the 720×450, 511×293 and fullscreen 1280×800
clients matched every RGB byte from the retained Tower oracle. Both
decoration choices restored their client and frame insets after Alt+Enter.
The X11 desktop used a virtual output at 60 Hz. A separate layer-free
exclusive run launched at FIFO latest ready (1000361000), switched to FIFO
then IMMEDIATE, left fullscreen and returned at the requested 1280×800
60/1 timing. Physical scanout and tearing remain unmeasured.

Sway 1.7 with wlroots headless and Pixman, SDL Wayland and Mesa 22.3.6
llvmpipe offered MAILBOX and FIFO. After V, the live mode query found
no IMMEDIATE. The sole chain completed 68 more successful presents,
100 in total, with matching captures on either side of refusal. The
display-free Tower recording checked SDL repeat and key-up, a refused
request followed by acquisition on the same chain, and a failing list
query. Strict unsupported launch exited 1 on the original and successor.
The capture and validation layers use Vulkan headers 1.3.239. They warned
about the newer latest-ready device extension and its pNext on both NVIDIA
executables. The core traces retain the mode and successful presentations.

Host 4 used a Ryzen 7 5800H (8 cores, 16 threads, quota 15.36 cores),
one game at a time, one frame in flight, the bundled Tower driver at one
compile job, LLVM 19.1.7 and GNU ld 2.40. Three warm paired 120-frame,
two-key GPU runs at 720×450 took 2.33–2.34 s before and 2.45–2.48 s
after. Median summed user/system CPU was 1.31/1.41 s and median peak
RSS 100552/97560 KiB. The successor performed two additional retire/create
cycles. A separate ltrace run measured 92.7 and 88.4 ms from the first
surface query to the return of the first successful new-mode present.
These include tracing and the frame-loop delay. Each preflight allocates
one transient array of advertised u32 modes (12 bytes for the three
NVIDIA modes). The query frees it before retirement.

LLVM ASan address checks completed four switches. Leak checking reported
27920 bytes in 15 allocations on both four switches and four resizes of
the original, and 5584 bytes on the original single-generation control.
Allocation caller PCs map to libnvidia-glcore.so.615.71.09. A driver
preload trial aborted at startup. GPU TSan had two address-layout startup
failures and an internal fatal signal on the third attempt. The software
Wayland TSan run switched MAILBOX to FIFO, refused IMMEDIATE and completed
100 frames after 16 startup failures. Tower source-level UBSan and
instrumentation inside SDL and the drivers remain open. A Wayland virtual
keyboard introduced with V already pressed crashed both executables in
SDL keyboard_handle_enter via xkbcommon. Giving the new keyboard 180 ms
to initialize reproduced the refusal cleanly. The early-input controls
and debugger stacks accompany the evidence.

The package window was rebuilt again from its final archive and matched
its SHA-256 bf751b0bd6359df739c7569a421225e93ae004957a29cb564b1f49f66f6ead0d.
The recording and a bounded replay passed. The evidence includes the
full-index patch against the producer blobs, Git source bundle, package,
host commands, return codes, raw traces, timing samples, screenshots,
oracle and module hashes. The offline audit regenerates retirement
receipts and checks captures. Its first draft compared the entire X11
metadata dump. Fullscreen restoration changed the X colormap installed
flag. The geometry audit compares window ID, coordinates, size and border,
checks the WM properties independently and retains both original dumps.
