# Win64 nested fragment qualification on host 11

**Pass on Wine 8.0.** The unmodified Win64 PE and SDL from bb3ab970 drew the nested Tower fragment on the physical Quadro RTX 6000. The ZIP passed its file manifest after fresh extraction. Its original and edited sources rebuilt into the exact SPIR-V modules bound by the pipelines. Every sampled RGB byte matched a linked Tower CPU run. The two windowed extents also matched the sealed Linux desktop and client RGB bytes.

| Window phase | Client and Vulkan drawable | Successful presents, original / edit | Blue pixels | Ivory diagonal | Orange → green pixels |
| --- | --- | ---: | ---: | ---: | ---: |
| Open | 720×450 | 83 / 74 | 101025 | 450 | 222525 |
| Resize | 511×293 | 57 / 58 | 42778 | 293 | 106652 |
| Desktop fullscreen | 1440×900 | 87 / 90 | 404550 | 900 | 890550 |
| Restored | 511×293 | 60 / 60 | 42778 | 293 | 106652 |

The capture used the client rectangle measured on the presented desktop. The independent Tower checker read each pair of tightly packed RGB files and compared every position. In top-left coordinates x < y stayed (20,100,180), x == y stayed (255,255,224), and x > y changed from (225,84,40) to (24,170,90). Both Alt+Enter cycles restored the decorated client to (125,105), frame extents 1,1,20,5 and the same complete resized image. The PE logs and Vulkan swapchain create calls report the four drawable extents in the table. The WM geometry and fullscreen state are under logs/.

**Completion and identity.** In each trace module handles 26/27 supplied the vertex/fragment main entries of pipelines 37, 46, 55 and 64. Each pipeline was bound for three-vertex draws in command buffer 25, submitted on queue 23 and presented to its matching swapchain. The traces have 287 and 282 successful presents respectively, the same number of draws and submissions, 574 and 564 successful fence waits, four successful device idle calls per trace and corresponding retirements. Both processes exited 0 on normal close. A separate packaged launcher smoke run reported presented_frames=120 and returned 0. It is excluded from the trace counts.

| Sealed input or result | SHA-256 |
| --- | --- |
| Win64 PE | e6bf7bec26d256c74960a6a74550eb81e1638c3e78fcbbd5682eff84ea9cb493 |
| SDL3.dll | 66844f10251cc1c10619ed5d8e4e3224f564900ee6d69ba87d63de782addae40 |
| Linux x64 towerc | 76263eb6c4cfbfec293a653eb1703c5f2fa9518d8bc1600da06fff55c23e7be7 |
| Vertex | 3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7 |
| Original fragment | bd6ae9e15a9023ba0b3c450c1bf8cc8b9a74b0b619a426f152d81215dd3fa58c |
| Edited fragment | 335b6b27084623e4f29677199eec84962adbc941c4bd17139fa4ded349380273 |
| Portable ZIP, 54,084,910 bytes | a0c68775a528631922df7f14d5beb75f46fb290f75c42df3012fcd79b1d2ef42 |

Both registered archives and all 14 named members matched their sizes and checksums. The four bundle pulls went from public a580e70a through 4208fcb6, 54587a7a and 464a8451 to fe36feb7f0eb0f36a1d597779a3add3a68449322. Host 11 reused the verified ordinary driver and adjacent resources from the Linux acceptance packet. Its earlier path-matched clean rebuild is recorded in retained/linux-replay.log. Host 11 independently invoked this driver at jobs 1 and 4 on each of the two fragments and the common vertex, ran spirv-val for Vulkan 1.1, and compared all six products to the sealed bytes. The two 748-byte fragments differ by the change from 2643169 to 5941784 in the source. The 856-byte vertex, executable, SDL DLL and Windows launcher match bb3ab970. Process maps identify the PE and DLL from the fresh extraction.

**Host and limits.** Slot 11 is Linux x86-64 with two Xeon E5-2699 v4 sockets, 88 available logical CPUs and quota 10.56 CPUs. One Win64 application ran at a time. SDL selected Windows. Wine 8.0 exposed Win32 Vulkan through Xlib on the 1440×900 virtual desktop. The selected hardware was adapter 0, NVIDIA Quadro RTX 6000, UUID 26f60f6cead65faf0253a959b2e93a2d, driver 615.71.10, graphics/present family 0. The swapchain used BGRA8 UNORM and FIFO. Native Windows/WDDM, physical scanout, alpha and other drivers remain open. There is no GPU timing or renderer/compiler implementation change in this qualification.

**Setup diagnostics.** The first private Wine prefix initialization lacked the SDK zlib1.dll required by Wine user32. Adding it after Wine had created an incomplete prefix still left kernel32 unavailable. The successful fresh prefix had that DLL before first initialization. Its Wine service diagnostics, both failed setup stderr logs, and the successful runs are retained. Both captured applications had empty stderr. An initial CPU link using the partial SDK alone could not find libc.so.6. The successful private sysroot used that SDK's CRT and this host's glibc runtime. Newly linked CPU output at all three extents matched the sealed CPU executables. RUN.md describes replay.
