# Win64 window placement and presentation on host 12

The supplied integration passed the Wine/Win32 acceptance check on a physical NVIDIA GeForce RTX 3090, driver 565.57.01. Both checked-shader launches preserved the 511 × 293 client at screen origin (170,140) through decoration changes and a desktop fullscreen round trip. The CPU oracle matched every client pixel at all 26 checkpoints. Native Windows desktop composition, WDDM and physical scanout remain unverified. Host 12 was the assigned Linux GPU worker.

## Actual window and frame

A separate Tower PE queried the running HWND with GetWindowLongA, GetClientRect, GetWindowRect and ClientToScreen. The client RECT began at (0,0). The table gives the measured right/bottom-exclusive rectangles after the initial resize. Both launch directions reached these states.

| Effective state | HWND style / exstyle | Client RECT | Client origin on screen | Outer RECT | Openbox frame L,R,T,B |
| --- | --- | --- | --- | --- | --- |
| Decorated | 16cf0000 / 100 | (0,0,511,293) | (170,140) | (166,117,685,437) | 1,1,20,5 |
| Undecorated | 96cf0000 / 100 | (0,0,511,293) | (170,140) | (170,140,681,433) | 0,0,0,0 |
| Desktop fullscreen | 96020000 / 0 | (0,0,1280,800) | (0,0) | (0,0,1280,800) | 0,0,0,0 |

Style values are hexadecimal. Both floating styles included WS_VISIBLE, WS_CLIPSIBLINGS, WS_CLIPCHILDREN, WS_CAPTION, WS_THICKFRAME, WS_SYSMENU, WS_MINIMIZEBOX and WS_MAXIMIZEBOX. Both had WS_EX_WINDOWEDGE. Undecorated also had WS_POPUP. Fullscreen retained WS_POPUP, WS_VISIBLE, the two clip flags and WS_MINIMIZEBOX. The Windows API observation belongs to Wine's user32 implementation. The Win32 outer RECT gives decorated insets of 4,4,23,4. Wine's X11 driver supplied Motif hints, and Openbox owned the visible frame with insets of 1,1,20,5. Each *.screen.png shows the whole private desktop and each *.client.png is its measured client crop. The HWND bits alone would have given the wrong answer about visibility of the title bar.

The initial 720 × 450 windows both had client origin (280,175). The initial decorated outer RECT was (276,152,1004,629), and the undecorated one was (280,175,1000,625). The observer issued one SetWindowPos to establish the odd size and placement. All later probe calls were read-only. The decorated launch kept HWND 0x60046. The undecorated launch kept 0x70036. Each had one Wine top-level XID throughout. The per-phase HWND, pid, foreground HWND, X11 geometry, frame extents and Motif hints accompany the captures. SDL resize and pixel-size events, the HWND dimensions and the Vulkan image extents agreed at the observed scale.

Each focused initial B changed the floating style once. SDL delivered 38 repeated B keydowns in each run. Holding, release, a fresh fullscreen B and a B sent while the separate control had focus produced no further change. Alt+Enter restored the chosen floating style and its outer RECT. The next fresh B restored the starting style. V switched FIFO to IMMEDIATE and back. Alt+F4 delivered the real SDL close request, quit and window destruction. Both processes returned 0.

## Rendering and lifetime

Wine exposed VK_KHR_win32_surface to the PE. GFXReconstruct recorded Wine's host Vulkan calls using one Xlib surface. In each independent capture the instance, physical device, surface, device and queue had trace-local IDs 19, 20, 21, 22 and 23. Family 0 supplied graphics and presentation. GPU UUID was cd3d9791fe794e0b3ec29fc16b74d31c. Decoding checked each acquire, image index, fence wait, draw, submit, second wait and successful present. Device idle preceded destruction of the fence, views and chain. The queue, device and surface survived each change. The offline check compares the two actual stage binaries from each full trace with the shipped modules.

| Chain | 29 | 38 | 47 | 56 | 65 | 73 | Total |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| State | Initial | Odd client | Fullscreen | Restored | IMMEDIATE | FIFO | |
| Decorated launch presents | 91 | 367 | 114 | 144 | 72 | 232 | 1020 |
| Undecorated launch presents | 93 | 371 | 116 | 145 | 71 | 233 | 1029 |

All generations except 65 used FIFO. Capture prefixes showed presents advancing during held/released B on chain 38, fullscreen B on 47 and fresh B after restore on 56. Each full trace ends with destruction of the final swapchain, device, surface and instance. The odd-client RGB SHA-256 was 9993a12dd43a35e70f9760953be246468ef270a0f5c00cf659a27fafad92bd9a. It agrees with both retained host-2 results. The 1280 × 800 hash also agrees with the retained Linux reference. Both upstream offline verifiers ran against their own original recordings. No Linux game execution supplied a candidate Win64 result.

## Controls and cost

The earlier 8e36aceb PE and the reconstructed PE each ran the ordinary castle and shader workloads for 420 frames on the RTX 3090. Each odd-client shader capture matched the Tower CPU oracle. The independent 7 × 9 castle PBM, scaled into the measured client with the expected background, matched the full castle frame on both builds. The 2 × 2 RGBA8 controls ran separately as a Win64 PE. Both guarded rows contained 112233ff112233ff at pitch 12, with guard bytes preserved. Short pitch, short destination span and short source were rejected. The two named fixture source files were absent at a580e70a. The 6d84c61a blobs and retained SHA-256 identities matched. The 20-byte destination span is the retained fixture's contract.

Only after these pixel checks did we time 220-frame, FIFO, layer-free runs. One window and one in-flight frame ran at a time on the AMD EPYC 7282, 16 cores / 32 logical CPUs, cgroup quota 15.36 cores. The two PEs used the same persistent Wine server, checked shader files, odd resize, four B presses and private 1280 × 800 Openbox desktop. A warm-up per executable/workload preceded three interleaved measured samples. GNU time measured Wine running the PE directly. Its wall time includes startup and frame pacing. CPU and peak RSS are for the measured process and exclude the separate Wine server and X server.

| Median | Before wall s | After wall s | Before CPU s | After CPU s | Before peak KiB | After peak KiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Castle | 4.00 | 3.93 | 2.29 | 2.18 | 172276 | 172204 |
| Shader | 3.91 | 3.92 | 2.20 | 2.19 | 172376 | 172888 |

The four B presses changed style four times on the candidate. The predecessor ignored them. The data support similar end-to-end cost at this sample size. They do not isolate driver allocation cost or per-toggle latency. The handler uses stack-local window state and borrows the existing window. Driver allocation counts were not measured.

The instrumented 350-frame candidate run mapped the Khronos validation layer with synchronization validation requested. It covered B, fullscreen, restore and V, exited 0 and emitted no VUID or validation error. The loader logged warnings about the explicitly requested layer. An unsupported MAILBOX launch exited 1 and logged the two available modes. Wine initialization diagnostics, negative control logs and statuses are retained. The supplied LLVM/MinGW kit has Linux compiler-rt and no Win64 ASan/UBSan/TSan runtime. This packet makes no Win64 memory or race sanitizer claim. No further runtime correction was needed.

## Source and handoff

Source 06a77a28812b33004cf29d1561bd8d2b9c9892c6 is the supplied two-file patch applied to 0496641914a6af19a6b7ec4ad79e298bcab8516c. The recovered patch SHA-256 is 9fac2b89c4f21d8d6120cf1e71279cdbb7c07eb23c486ba907ee18d0890fbcf2. Window blob 6d7a672c52317857f0bd04336b2355100b404c4f, native window b7c56561029482d4539af165b0665b09a43f9c45 and integrated shader pipeline dbf7d736d97817a46aadc5f9953a4ac5ac87651b were used in the build. The Linux kit supplied the 40-file Tower closure inventory. The actual Win64 depfile identifies the wrapper, imports, Windows runtime and link libraries. The original pinned compiler, one-job LLVM 19.1.7 build, PE entry and SDL3.dll were retained. A separate clean build reproduced PE SHA-256 2193d0a9f2388daf5703197418834e71e19310c5ba00edc2407992b8c07ace16. The local main source bundle is bounded by public a580e70a. The original 8e36aceb bundle and PE package remain available separately for review.
