### Alt+Enter on the ordinary SDL3 game window, host 11

Assignment e711e3be-e151-4c5c-bcf6-d5ced6cbf5fd used a private main at
73043bbff0f54736791fdc242ec6c114fbd181f7, which contains the game at
97d5640497fba92818bf9578705218996f16a384 over 58744ad2. The verified
235dc726 archive and host11.bundle matched SHA-256 75971ed9cde5f2758febffbb6282f551f538338bb2ed3595ca43c3a96137ab3f
and d737b28a6ef73e4e920f169593c7d33e845b12e7a120cd048b5305e0159f9a43.
The shared checkout lacked the private prerequisite. Bundle verification
succeeded in the retained checkout. The 9915644a archive matched
286bb8ef6e9f67c75f7b51d24df5142789ab1ad5fc37acfcb94a55007deac094.
The manager supplied the two-file da69417c startup delta as gzip SHA-256
6f4b085304836f24fc335f51cb73e295965ba54135bba6ef8bbd44b1a99745b3.
After hash verification and git apply --check, 21fe28a4 recorded those
inputs. The full da69417c commit was unavailable in the shared checkout.

The prior poll loop consumed quit alone. In both retained executables a
real Alt+Return on the manually positioned 866×502 window left it windowed.
The new loop decodes SDL_KeyboardEvent only on key-down and accepts either
Alt modifier with Return or keypad Enter on the first press. Clang checked
the SDL 3.4.20 target headers for Linux x64 and Win64. The corresponding
Tower LLVM functions read key at byte 28, modifiers at 32, down at 36 and
repeat at 37. Both event buffers are 128 bytes with alignment 8. The pinned
Tower compiler rejected hexadecimal integer syntax on the first build.
Decimal SDL constants compiled through the ordinary package build.

SDL owns windowed geometry. The loop remembers the windowed border flag
before entering fullscreen and passes the startup-selected exclusive
timing by value to window_apply_mode on each request. That helper
re-enumerates modes, synchronizes the change and checks the actual result.
A confirmed transition marks the existing swapchain dirty. The surface,
device, command recording, startup mapping frame, latest-ready test and
frame budget continue through their existing paths.

On the Quadro RTX 6000, driver 615.71.10, graphics and present family 0,
real XTEST keys drove the Win64 PE under Wine 8 and the Linux x64 ELF on
TigerVNC/Openbox. The matrix exercised all four startup modes, a separate
Return press, a held chord through keyboard repeat, key release, three
round trips after a move and resize, and Alt+F4 from fullscreen. Each
window retained its original client ID, windowed geometry and WM frame
hints. Each cropped root capture matched every pixel of the independent
castle oracle. The 720×450 captures also matched the retained rasters.
The desktop and client list matched before launch and after close.
Wine switched the output between 1280×800 and 1024×768 at 60 Hz. Native
X11 granted exclusive at 1280×800, 61440000/1024000 Hz, and retained the
existing refusal for an alternate TigerVNC timing. A GDB control started
exclusive with preferred refresh, left fullscreen, and changed only the
second SDL_SetWindowFullscreen entry argument to windowed. Despite SDL
returning success, the sample diagnosed the denied grant and exited 1.

Build source dd734c550ddeca7a1eb54c65b8cbd1971916bc7c reproduced the ELF
and PE byte for byte with the pinned bootstrap and one Tower worker. Each
freshly extracted package passed the preferred-refresh exclusive round trip.
A real Openbox Alt+right-button drag resized each borderless client from
720×450 to 810×508. Alt+keypad Enter entered desktop fullscreen, Alt+Return
restored that rectangle, and both bounded runs completed exactly 480 frames
with exit 0. Invalid CLI returned 2. Missing adapter, unavailable timing and
unsupported present mode returned 1. Wine refused advertised latest-ready
when its device feature was unavailable. The native latest-ready run
retained mode 1000361000 across toggles. Wine retained immediate mode 0.

With Vulkan loader 1.4.328, API dump and Khronos validation 1.4.363
including synchronization validation, the retained and changed samples
each created and destroyed one VkDevice. Each used one surface. The
retained runs retired two chains each (initial and resize). Both changed
runs retired nine, each with a successful device-idle wait before the
matching destroy. Linux presented 522 times with 1,044 successful fence
waits, and Wine presented 503 with 1,006. The corresponding retained
figures were 325/650 and 321/642. All audited acquires and presents
returned VK_SUCCESS. The four validator runs recorded zero validation
warnings and errors. The differing counts reflect interactive run lengths.

The host had a Xeon E5-2699 v4 and 88 logical CPUs. One active application
ran per measurement. FIFO and adapter 0 used the same desktop, hardware,
frame count and alternating retained/candidate executions. The binaries
printed identical diagnostics for each bounded pair. Component medians
of three warm process samples follow, with wall/user/system seconds and
maximum resident KiB. Native 12 frames went from 0.46/0.04/0.27/89564
to 0.57/0.05/0.28/89468. A ten-pair repeat reversing order every pair
gave 0.495/0.050/0.275/89260 and 0.470/0.050/0.280/89226. Native 120
frames went from 1.57/0.10/0.37/89120 to 1.48/0.09/0.35/89284.
Wine 12 frames went from 2.50/0.99/1.35/194928 to 2.57/1.06/1.38/193768.
Wine 120 frames went from 3.64/0.97/1.52/194240 to 3.62/1.01/1.50/192900.
These include process startup, WSI waits and the frame-loop delay.
GPU latency, physical scanout and application scaling were unmeasured.
Key decoding and saved mode state use stack values. SDL mode enumeration
and swapchain creation use the existing allocation paths.

Native ASan with leak detection disabled completed the exclusive matrix
through the ordinary instrumented main, including real input and close.
Unfiltered LSan exited 1 with 16,752 bytes across nine allocations after
three chain lifetimes. A matched eleven-chain run alternated the same
two drawable extents using WM resizes in the retained build and hotkeys in
the candidate. Each reported 61,424 bytes across 33 allocations. Both
allocation callers on both live maps fell in libnvidia-glcore.so.615.71.10.
TSan failed ASLR setup (shell status 139), then stopped on a fatal signal
in a retry (66). There is no completed threaded sanitizer result.
Win64 sanitizer coverage, Tower source-level UBSan, native Windows/WDDM,
Wayland live toggling, macOS, multi-display and physical scanout remain open.

The host packet includes target ABI assertions and emitted LLVM, real key
and drag commands, 178 PNGs with geometry and full-raster checks, signed
exit controls, Vulkan API dumps, link maps, per-run timings, a bounded
Git bundle and both ready-to-run archives. The Win64 SDK members retained
their 235dc726 hashes. The accepted Linux SDL library retained its original
hash. The build and package hashes are in the packet. The initial ABI probe
imported host headers on the Win64 compile. Isolating its target sysroot
fixed it. Other harness pilots located the dump layer's appended .txt
suffix, installed the missing XZ utility, and corrected the expected text
for the existing latest-ready failure. The corrected checks ran to completion.
