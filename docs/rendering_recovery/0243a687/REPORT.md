## Native Wayland decoration changes on a floating presentation surface

Host 4, rendering qualification 0243a687-31f6-5ff5-8ad0-2aadb0a99625.
The acceptance check compared the negotiated decoration, visible frame,
configured client size, SDL logical and drawable extents, committed buffer
and every visible client pixel after each input. It also required continued
successful Vulkan presentation through a compositor frame refusal and a
clean compositor-initiated close.

The three manifest archive digests and both required 8e36aceb member
digests verified. Its bounded source.bundle had tip b2c2fb43 and contained
0496641914a6af19a6b7ec4ad79e298bcab8516c. The supplied uncompressed patch
had SHA-256 9fac2b89c4f21d8d6120cf1e71279cdbb7c07eb23c486ba907ee18d0890fbcf2.
Applying it on isolated main produced the specified example blob 6d7a672c
and native window blob b7c56561 at 68fa4d34. The 83bd1b91 Linux kit
provided the compiler, SDL 3.2.24, vertex/fragment modules and Tower CPU
oracle. Both builds used all 40 Tower inputs and the host runtime IR from
their respective Git trees. Replaying the retained X11 pixel and Vulkan
audit reproduced all 30 baseline and candidate records. X11 kept 511×293
with either frame.

The private 9decab3b route used Sway 1.10.1, wlroots 0.18.2, headless
outputs and Pixman. Xwayland was disabled. SDL_GetCurrentVideoDriver
returned wayland and Vulkan created a Wayland surface. The Vulkan device
was Mesa 22.3.6 llvmpipe, LLVM 15.0.6, a CPU implementation, UUID
6d65736132322e332e36000000000000. Both families were 0. Sway advertised
xdg-decoration. SDL created an xdg_toplevel decoration directly. No
libdecor frame was observed. HEADLESS-1 supplied a 1600×1000 scale-1
output at 60 Hz. All odd-size checks ran on normally mapped floating clients.
Sway's IPC rectangles locate pixels in its own screencopy.

On the exact integration, Sway kept the outer size when switching between
its normal title bar and client-side decoration mode. Removing the frame
configured 515×320. The sample then asked SDL to restore 511×293.
SDL reported 511×293 and submitted that buffer while Sway still allocated
515×320. The whole client screenshot failed the shader oracle. In the
reverse launch, adding the frame configured 507×266 while SDL still drew
511×293. After the round trip and fresh B, the submitted 507×266 buffer
left part of the 511×293 client uncovered. Raw logs and failing pixel and
extent audits are retained for both ordinary workloads.

Revision f07c0e4ef4456ff58da2b79506cff46dd6d216d8 ends the Wayland border
handler after reading the post-request state. The ordinary resize path
then fits the swapchain to the configured client. It adds no allocation or
retained state. Merge 39cfec3a on the assigned 56aef337 base contains the
same 41 build inputs. The package rebuild reproduced both ELF SHA-256
values, 12cdd6a286d2bc56d6b0fed5a7dfe9d2d80d986b2e82e96e6ff3c2805a507326
before and a91b0fa9763d9e66b2960ac36d0aa6f1c6fae483fee65b92cff3a1ddd8090230
after.

| Fixed launch | Odd client | First B, held and released | Fullscreen | Restored | Fresh B | Successful presents |
| --- | --- | --- | --- | --- | --- | ---: |
| Shader, default | 511×293 | 515×320 | 1600×1000 | 515×320 | 511×293 | 347 |
| Shader, --undecorated | 511×293 | 507×266 | 1600×1000 | 507×266 | 511×293 | 352 |
| Castle, default | 511×293 | 515×320 | 1600×1000 | 515×320 | 511×293 | 351 |
| Castle, --undecorated | 511×293 | 507×266 | 1600×1000 | 507×266 | 511×293 | 356 |

Each of the 40 checkpoints matched its whole-client CPU reference. At
511×293 the shader RGB digest was 9993a12dd43a35e70f9760953be246468ef270a0f5c00cf659a27fafad92bd9a.
For the default launch, 12,875 title-strip pixels differed from the empty
output at the odd size. B requested client-side mode 1. Sway configured
mode 1 and its 515×320 toplevel, SDL acknowledged surface serial 16,
the title rectangle disappeared and the output outside the client matched
the empty output. The application supplied no client-side frame. Fresh B
requested server-side mode 2 and the title strip returned. In a separate
buffer capture at odd size, toggled and fresh B, three rendered slots
matched the independent BGRX reference including row padding and the
other two were zero. SDL logical size, drawable, actual shm buffer and
compositor client extent agreed.

Both shader launches received 42 repeated B keydowns. The held and released
checkpoints retained the post-toggle chain. Fullscreen B left the fullscreen
chain and mode intact. In the default run SDL window 0x57a8ad080d60,
Sway container 7, wl_surface@3, xdg_surface@38 and xdg_toplevel@35 survived.
GFXReconstruct recorded one surface (2), device (4) and queue (5) per run.
Its ledger checked each acquire, fence wait, submit, second fence wait and
present, including the acquired image. Each generation waited idle before
retiring its fence, views and chain. The compositor delivered xdg_toplevel.close
and each game exited 0. Embedded shaders extracted from the trace matched
the two kit modules byte for byte.

A title-specific Sway border-none rule exercised a visible frame refusal.
Fresh B requested server-side mode 2, Sway configured 2 and SDL cleared
its borderless bit. The output still had zero frame pixels and all 149,723
client pixels matched. Successful presents advanced on chain 75 from 297
at restore to 323 after B. V switched MAILBOX to FIFO on chain 88 and
close succeeded. Under ordinary FIFO startup the driver refused IMMEDIATE
and continued FIFO on the same chain. An initial policy trial using only
default_floating_border allowed the title bar to reappear. A separate
original MAILBOX buffer observer stopped the compositor, exhausted its
images and recorded acquire result VK_NOT_READY and game exit 1. The
uninterrupted compositor is the input for the live usability test.
The original build also passed the frame-refusal sequence with Sway running.

The Tower recording fixture passed. The legacy 2×2 RGBA8 CPU fixture at
recovered 6d84c61a matched both checksummed sources, pitch 12, guards and
short-pitch/span/source rejections. The fixture paths are absent from
a580e70a itself. The shader and castle checks use separate full-frame
oracles. The packet's REPLAY.md gives exact commands, inputs and expected
exit statuses. Its audit.tsv files retain the raw SDL flags alongside
the decoration request, configure, frame pixels, extents and presentation
ordinal. An initial audit counted three decoration requests at startup
and across the toggles. Undecorated startup first negotiates the created
window's default style, giving four requests over the run. The corrected
audit checks the selected count and each phase's actual mode.

Timing used the same host, AMD Ryzen 7 5800H, 8 cores/16 threads, quota
15.36 CPUs, one live game, two llvmpipe raster workers and one in-flight
frame. Tower compilation used one job, LLVM 19.1.7 and GNU ld 2.40.
Warm-up plus three paired, interleaved layer-free samples per executable
and workload used the same resize, four B presses and 150 FIFO frames.
Final output pixels matched in every sample. Normal frames incurred four
additional extent changes with the fix. The fixed-frame control kept
the extent identical. Figures are median wall seconds, summed user/system
CPU seconds and peak RSS KiB, including launch and teardown.

| Policy and workload | Exact integration | Fixed |
| --- | ---: | ---: |
| Normal, shader | 2.45 / 0.32 / 77412 | 2.51 / 0.33 / 78744 |
| Normal, castle | 2.43 / 0.19 / 64424 | 2.49 / 0.22 / 63976 |
| Fixed frame, shader | 2.51 / 0.32 / 77336 | 2.51 / 0.31 / 77048 |
| Fixed frame, castle | 2.50 / 0.19 / 63948 | 2.50 / 0.20 / 64236 |

LLVM ASan instrumented the game and linked Tower runtime. Four live toggles,
150 frames and displayed shader pixels passed address checks with leak
detection disabled. Leak checking exited 1 for both executables with
240 bytes in three allocations. The caller PCs in both runs map to the
same Mesa libvulkan_lvp offsets. Threaded TSan completed 150 frames and
reported driver mutex/condition destruction races at offsets 0x27d2fc
and 0x27d305, exit 66. Four other threaded starts failed on the process
personality call before main. Ten zero-raster-worker attempts hit that
same startup failure. The sanitizer logs, link maps and inlined handler
instrumentation are retained. Tower source-level UBSan, instrumented
vendor libraries, hardware Wayland scanout and a libdecor client-side
title bar remain unverified. The manager owns review and publication.
