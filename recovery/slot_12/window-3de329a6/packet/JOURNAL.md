## Focused Alt+Enter in the ordinary Wayland Vulkan window on slot 12

The rendering manager supplied assignment 3de329a6-ece1-4a48-830d-92e2c9786c93
against cf554cf2245b926e3a9e52c035b03276fd0ffad2. Its input archive and
12,224-byte source bundle matched the manifest. The shared main's opening
pull refused its unrelated tracked edit. A separate local main cloned from
the retained a3b620d3 source satisfied the bundle prerequisite 0e78d2f2.
The compressed manager delta matched SHA-256
6affb71591a470cf24eaeb623e948e0df60920ddd2354b4c705cfd23a1dbda51
before applying it to the index. Local commit a031354d558d1e3b25fc73857ed4ccd17373d500
has the requested window blob 297ea7461f107444ac13e5eb97572e0760422b15 and
native window blob b1052f2d575c61d6568d855c96e768552ffc3c86. The third
changed input defines VkPipelineDynamicStateCreateInfo. The depfile lists
39 inputs. Every packaged source matched its entry. The named integration
31ff227423c6034e7d9b3d70f282849cc61da8b3 is the manager's comparison
revision. The local runtime commit identifies the exact tested source.

The completed 5117a30e package supplied its ordinary driver, resources and
both generated shader files. The two modules matched those extracted from
the live graphics pipeline. The package uses the dual SDL 3.2.24 library
from 9f88ff3c. Its archive and DSO passed the prior checksums. An independent
fresh extraction rebuilt the same window ELF with the supplied window sources,
LLVM 19 and GNU ld. No compiler or shader-stage implementation was rebuilt.

Sway 1.7, wlroots 0.15.1, Pixman and the virtual HEADLESS-1 output ran at
1600×1000 and 60000 mHz, with scale one and Xwayland disabled. The SDL
Wayland route selected Mesa 22.3.6 llvmpipe, a CPU Vulkan implementation.
NVIDIA-only discovery failed at vkCreateWaylandSurfaceKHR with
VK_ERROR_OUT_OF_HOST_MEMORY. The retained desktop tools had been cleaned
up. Their original Sway configuration and matching packages restored the
desktop in a private prefix. The first SDL probe missed libwayland-egl.so.1.
Installing that declared dependency in the private prefix repaired the probe.
An initial resize missed the target height by the 25-pixel Sway titlebar.
Accounting for deco_rect separately made the requested client 511×293.

The operator resized and moved a focused floating window. Wtype sent each
chord through Sway's virtual keyboard protocol. The test configured no
shortcut for Alt+Enter. The game received wl_keyboard events on its focused
xdg-shell surface. Return alone left the size and mode intact. Holding
Alt+Return for 1350 ms with a 200 ms repeat delay and 25 Hz repeat rate
entered fullscreen once. A capture taken during the hold and another after
release confirmed fullscreen. A fresh chord restored the resized client.
Alt+keypad Enter entered again, then a compositor close exited zero.
Decorated and undecorated windows restored the original frame geometry.
Sway put the decorated client at (105,112) with a 25-pixel header and
2-pixel side borders. The undecorated CSD client occupied (103,87) without
a visible frame. The client requests border and mode policy. Sway owns
placement, decoration negotiation and output configuration.

Startup desktop and exclusive each returned to a decorated window on their
first chord, then restored the manually selected size on subsequent cycles.
The exclusive case granted SDL's 1280×800 buffer at 60/1 on the unchanged
1600×1000 compositor timing. A 60000/1001 request exited 1 before creating
a buffer. It left the output unchanged. Compositor capture proves virtual
desktop content. Hardware Wayland and physical monitor scanout remain open.

A second shader run used a pointer drag on the decorated window's bottom
right border. A seat with no pointer accepted cursor IPC commands but kept
the original size. Connecting a TigerVNC viewer to WayVNC through the
private runtime directory's Unix socket supplied a virtual Wayland pointer.
A button-down, 209×157 drag and button-up changed the 720×450 client to
511×293. The game still used Wayland. It returned to the same extent and
frame after Alt+Enter. All seven captures of this replay matched.

Across six accepted runs, all 44 client crops from compositor captures
matched their reference RGB bytes. The castle oracle used the retained
7×9 bitmap, live phase color and center-sampled scaling for exclusive.
The ordinary two-stage triangle covered 324000, 149723 and 1600000 pixels
at 720×450, 511×293 and 1600×1000. Both smaller shader images matched the
retained X11 images too. On virtual X11, fresh bounded 120-frame launches
matched the previous castle and shader pixels on the NVIDIA GeForce RTX 3090,
driver 565.57.01, device UUID cd3d9791fe794e0b3ec29fc16b74d31c.

GFXReconstruct and Khronos synchronization validation were mapped throughout
the accepted Wayland runs. In each trace surface 2 and device 4 survived
every swapchain. The 34 generations completed 1762 ordered acquire,
fence wait, submit, fence wait and present sequences. After its final
present, each generation waited for device idle, destroyed its fence and
five image views, then destroyed its swapchain. Shutdown destroyed the
device before its surface. The first shader run drew 282 frames and the
pointer replay drew 289. Every draw bound its extent's pipeline and used
the reviewed vertex and fragment modules. There were no validation warnings,
errors or synchronization hazards in the accepted captures.

AMD EPYC 7282, 32 logical CPUs, quota 15.36 cores, one FIFO window, one
frame in flight. Using the same dual SDL, adapter, validation settings,
720×450 extent and 120 counted frames, a warm-up preceded three alternating
before/after pairs. Medians below show wall seconds, combined CPU seconds
and peak KiB. Raw user/system times and context switches accompany each run.

| Session and frame | cf554cf2 | a031354d |
| --- | --- | --- |
| Wayland castle | 2.04 / 0.66 / 84024 | 2.04 / 0.63 / 84772 |
| Wayland shader | 2.06 / 1.19 / 98112 | 2.06 / 1.21 / 97856 |
| X11 castle, repeated after castle pixel control | 1.49 / 0.53 / 88508 | 1.50 / 0.54 / 88616 |
| X11 shader | 1.51 / 0.54 / 88708 | 1.53 / 0.57 / 88648 |

The previous a3b620d3 X11 medians were 1.51 and 1.52 s for castle and full
shader. Separate glibc heap samples for the 120-frame Wayland shader
granted 95,928,815 / 95,929,606 bytes with peaks of 13,929,349 /
13,929,412 bytes before/after. These measurements include driver work and
FIFO pacing. With tracing enabled, keyboard delivery to the first new
buffer commit after the configure took 16.936–25.411 ms across 17
chords. These are client protocol timestamps. Monitor latency is unmeasured.

LLVM 19 ASan and TSan instrumented the optimized window entry (the event
handler inlines into main) and host allocation runtime. Each sanitizer
exercised three keyboard transitions and closed from fullscreen through
the normal window entry. Address-only exited 0. TSan failed at startup
nine times at the container personality check before one completed run
exited 0. Ordinary leak checking returned 1 with 4079 bytes in 10
allocations. The 512-byte direct caller mapped to Mesa. Eight other caller
PCs mapped to Khronos validation and the remaining string allocation to
libstdc++. Keeping Mesa resident left 3567 bytes in nine allocations.
With Mesa resident and validation disabled, leak checking exited 0.
The ordinary leak result remains open. SDL, the Vulkan loader, drivers,
and validation were release libraries. Tower source-level UBSan and
physical Wayland presentation remain unverified. No additional platform
fix was indicated by the functional replays.
