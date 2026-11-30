## Wayland floating restore and hidden FIFO close after output removal

On host 12, implementation `1e981e1b` passed the six-second hidden-close
check on private Sway 1.10.1 with wlroots 0.18.2 and Pixman. Assignment
`28040b76-b7c6-4ec9-83bd-7ec3aef1c157` retains the traces, source
bundle, live commands and first-frame pixel comparisons.

**Inputs.** Both manifest archives and both separately declared members
matched their sizes and SHA-256. The advertised 8e36aceb bundle tip
`b2c2fb43` has the scaffolding tree of `04966419`. Integrated baseline
`42069b79` applies manager patch SHA-256
`196e60333645e931737cf2f0cf57ba750e13a51a94df1e4d61af094c5bb042d2`.
The standalone `81b6f799` reader and test predate the manager's check
that a failed display query preserves the previous snapshot.
The signed nested Linux kit from 9decab3b supplied towerc, its Linux
runtime prefix, SDL 3.2.24, SPIR-V and the full-frame CPU oracle.
All 39 depfile inputs matched the respective integrated code trees.
GNU ld and LLVM 19.1.7 built both x86-64 binaries with one compiler
worker. Mesa lavapipe 22.3.6 selected llvmpipe LLVM 15.0.6, device 0,
UUID `6d65736132322e332e36000000000000`, graphics/present family 0,
five BGRA8 UNORM FIFO images. All timings here are software WSI.

**Reproduction.** The same Alt+Return, fractional B fullscreen, B
disable, fullscreen migration, Alt+Return and small resize reproduced
the predecessor's blank A at (1668,230) and then (1617,203). In
`old-hidden/calls`, both SDL synchronizations on restore finished in
under 3 ms. The last acquire, its fence, submit and render fence all
returned VK_SUCCESS. The main thread entered vkQueuePresentKHR at
1795912377.420817 and never returned. Sway accepted close at the
six-second test boundary's start. The supervisor killed the tracee at
expiry and reaped its tracer. Device teardown never started during
the bound. The predecessor's manual move and its 82-pixel exposed
strip remain controls. Both archived compositor runs replayed byte
for byte against their check reports.

**Change.** The window records the display of its floating placement
when entering fullscreen. After that display disappears, leaving
fullscreen on Wayland drains/releases the swapchain and hides/shows
the same SDL window once. Sway gives the new xdg toplevel its position.
The wl_surface, SDL window, Vulkan surface and device survive. On
ordinary restore, including removal of an unrelated display, the
existing toplevel and saved placement survive. The product issues no
Sway command or global positioning request. SDL documents compositor
ownership of toplevel placement. [SDL Wayland notes](https://wiki.libsdl.org/SDL3/README-wayland)

On Wayland FIFO, the video thread requests a wl_surface.frame callback
for the impending buffer commit after successful acquisition and its
fence wait. The listener and callback data belong to the stack frame
running the SDL loop. SDL pumps the surface queue on that thread.
The next unchanged chain waits for feedback before acquiring another
image. The event wait yields for up to 50 ms when the compositor withholds
feedback. Reconfiguration can retire the old chain and submit a first
buffer at the new extent. Mode refusal still checks the gate. The
callback controls pacing. Fence, queue and device operations retain
their Vulkan lifetime duties. SDL's POSIX Wayland loader uses the same
symbol lookup for protocol interfaces. [SDL 3.2.24 loader](https://github.com/libsdl-org/SDL/blob/release-3.2.24/src/video/wayland/SDL_waylanddyn.c)
[Vulkan present semantics](https://docs.vulkan.org/refpages/latest/refpages/source/vkQueuePresentKHR.html)

**Pixels and close.** The 2400×1500 transitional buffer filtered to
1600×1000 on A and the first native 1600×1000 presentation matched the
predecessor's complete displayed RGB hashes. The ordinary remap placed
the client at (544,353). Its first 511×293 presentation and the first
613×347 resized presentation at (493,326) matched the complete CPU
RGB oracle. The observer stopped the tracer after the first matching
buffer commit, then confirmed the wire log stayed frozen across screencopy.
A 150 ms initial sample of the new mapping still showed the blank
desktop while Sway awaited its transaction. At 500 ms the first
committed image was visible with no intervening buffer. No-removal
and unrelated-removal controls kept the original client at (1668,230)
on B, with its resized filtered crop matching the oracle.

For the independent hidden test, a compositor rule placed the new
mapping off A from its creation. Neither the restored nor resized
client intersected the 1600-pixel output. Both captures equaled
the blank baseline. Sway sent xdg_toplevel.close, SDL delivered
528 and 256, device idle succeeded, five views and the chain retired,
then the device, surface and instance retired and the game exited 0.
Command-to-observed-exit upper bounds were 85.5 ms under ltrace,
40.6–42.7 ms on three untraced validation/capture runs and 42.1 ms
with both explicit layers removed. During the 600 ms hidden sampling
interval all three untraced processes accumulated zero CPU ticks
(100 Hz). There was one successful present on the final resized chain
in the traced hidden test. The full traces and retirement ledgers
identify each acquired image, both fence waits, submission and present.

**Matched cost.** The predecessor's steady profile ran 60 FIFO shader
frames per process on this AMD EPYC 7282 host, with 32 logical CPUs
and a 15.36-CPU quota. One warm-up and three alternating pairs per
extent and width used affinity CPU 0 or CPUs 0–3 with matching
LP_NUM_THREADS, the production allocator, warm files and sync
validation. Each displayed crop matched the oracle. These medians
include startup and compositor pacing.

| Pixels | CPUs | Old / fixed wall s | Old / fixed CPU s | Old / fixed peak KiB |
| --- | ---: | ---: | ---: | ---: |
| 720×450 | 1 | 1.03 / 1.03 | 0.17 / 0.17 | 101440 / 100120 |
| 720×450 | 4 | 1.06 / 1.06 | 0.29 / 0.30 | 100948 / 100100 |
| 1440×900 | 1 | 1.12 / 1.17 | 0.49 / 0.50 | 113260 / 108032 |
| 1440×900 | 4 | 1.14 / 1.18 | 0.76 / 0.76 | 112244 / 107512 |

Each paced presentation adds one client callback proxy, released on
feedback, invalidation or shutdown. The larger sample took an extra
40–50 ms per 60 frames. Raw faults and context switches accompany each
sample. Physical GPU costs, physical scanout, other compositors and
cross-platform runtime qualification remain open.

**Other checks.** The integrated removed-display fixture, wrapped WSI
V/refusal fixture with outstanding feedback, and pitch-12 guarded
17/34/51/255 CPU fixture passed. The last fixture's source blobs match
`3dd5f11f` over `a580e70a`. ASan with leak detection disabled passed the
real hidden resize and close. LSan with detection enabled exited 1 with
4,191 bytes across 12 allocations on both no-removal builds and the
repaired hidden run. Allocation caller addresses mapped to validation
(3,536 bytes), lavapipe (624 bytes) and libstdc++ (31 bytes).
TSan had eight startup failures on the repair and one on the baseline
when the container denied its ASLR personality change. Completed runs
exited 66 with the same two lavapipe race locations, +0x27d2fc and
+0x27d305. Instrumented Tower callbacks and native link maps are in
the packet. Source-level UBSan for Tower and instrumentation inside
prebuilt SDL, validation and Mesa were unavailable.

The review bundle advertises main at c72c4c4ac2b94585943709807940eb0e812694c2
and requires a580e70af42e67d5309c4121737fa9e21652a9dd. The separate fix
commit is 1e981e1b6087cb95bf6908d91e6a6cb428c668dc. Rebuilding its 39
depfile inputs from a fresh local main checkout of the bundle reproduced
the Linux executable byte for byte. An initial attempt to transfer the
base's entire history through local upload-pack failed on a missing
promisor object. The local hardlinked clone carried the available base
objects and successfully verified, fetched and fast-forwarded the bundle.
The first shared-checkout pull was refused because of a pre-existing
unstaged edit. All changes were made in the isolated checkout. Its final
rebase used the supplied source bundle. Nothing was published remotely.

The first build attempt linked against the LLVM prefix alone and lacked
libgbm. Reconstructing the original Debian desktop prefix resolved it.
The reference trace checker needs its absolute script path because it
changes directory before locating trace.jq. The first unrelated-output
control tried screencopy on a re-enabled head and stalled in grim. The
bounded supervisor drained the rejected run. The accepted unrelated-B
run kept A disabled and sampled the live game on B. The diagnostic
directories remap and new-* used intermediate builds. The final evidence
uses first-visible, migration, final-hidden, final-control, unrelated-B,
direct-1/2/3 and direct-nolayers. final-first preserves the early blank
sample with a 150 ms hold. acceptance.txt checks the release outcome.
