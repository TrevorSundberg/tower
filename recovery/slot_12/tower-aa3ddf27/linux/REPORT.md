# Live window decorations on host 2

**Linux GPU acceptance passed.** Run `./open_fragment`, focus the floating window and press B to hide or show its frame. Hold and release produce one change. Alt+Enter restores the style and size the player chose. V still switches presentation mode.

| Original launch | Client before B | Style after held B and fullscreen restore | Style after fresh B | Traced shader presents |
| --- | --- | --- | --- | ---: |
| 38f34f96 package | 511 × 293 at (135,127) | Decorated | Decorated | 507 |
| Candidate default | 511 × 293 at (135,127) | Borderless | Decorated | 485 |
| Candidate --undecorated | 511 × 293 at (134,107) | Decorated | Borderless | 482 |

Each candidate kept its initial resized client origin at every floating checkpoint. The visible Openbox frame insets were (1,1,20,5) or (0,0,0,0), and the corresponding Motif decoration field was 1 or 0. Each game kept its XID (0x40000e), Vulkan surface 2, device 4 and queue 5. Both resized swapchains (20) survived the hold and release. After restoring from fullscreen, the fresh B ran on chain 46. The trace prefixes record continued successful presentation at every checkpoint. The extracted stages matched the shipped SPIR-V bytes. Every pixel in the thirty baseline and candidate screenshots matched the retained Tower shader CPU oracle. All 149,723 odd-client pixels have RGB SHA-256 9993a12dd43a35e70f9760953be246468ef270a0f5c00cf659a27fafad92bd9a.

SDL delivered 17 and 18 repeated B keydowns respectively. Release left the mode alone. B in desktop fullscreen also left the chain and mode alone. Separate layer-free launcher runs covered the default castle, adapter 0, maximized and unfocused input, desktop startup, exclusive 1280 × 800 at 60/1 with latest-ready, V and a round trip to the chosen floating style. An unavailable MAILBOX startup exited 1. The original recording fixture passed. The independent Win64 input report covers an earlier Wine build's Alt+Tab behavior. It supplies no candidate Win64 B qualification.

**Refusal.** A second private Openbox display forced no decorations and disabled keepBorder. Starting from --undecorated, B requested decorations. The Motif requested bit became 1, Openbox kept zero frame extents and its undecorated state. The game printed ungranted_window_mode=0 and effective_window_mode=1. All odd-client pixels passed and successful presents advanced from 67 to 128 on chain 20. An earlier out-of-band experiment removed the Motif hint while SDL had its borderless flag set. Openbox drew a frame, but SDL continued to expose zero insets. The sample labels borderless as SDL-reported. The stock API cannot independently confirm a WM overriding that hint. The raw controls retain this experiment, a CARDINAL-typed hint Openbox ignored and its one-pixel keepBorder setting. SDL documents the distinction between border requests and the platform's available border-size observations. [SDL border API](https://wiki.libsdl.org/SDL3/SDL_SetWindowBordered) [SDL 3.2.24 X11 event handler](https://github.com/libsdl-org/SDL/blob/release-3.2.24/src/video/x11/SDL_x11events.c)

**Performance.** Host 2 ran Debian 12 on an AMD Ryzen 5 3600, 6 cores, 12 threads, CPU quota 11.52. Hardware runs selected the discrete NVIDIA GeForce RTX 3060, UUID 4c27900576da6475d3ee6f88f8a0699a, driver 615.71.09, graphics and presentation family 0. The private local-only TigerVNC screens used 1280 × 800 and Openbox 3.6.1. One sample, one game and one in-flight frame at a time. After on-device pixel verification, each executable ran a warm-up and three interleaved, layer-free, FIFO 220-frame samples with the same launcher, shaders, move, resize and four B presses. Baseline/candidate median wall time was 2.22/2.32 seconds, median summed CPU 0.41/0.42 seconds and median peak RSS 99620/99876 KiB. Four visible WM changes added about 0.10 seconds to that workload. The medians include launch, frame pacing and teardown. The handler borrows the existing window and uses stack-local state. No Tower heap allocation or owner survives the request. Driver allocations and physical scanout latency were not measured.

**Sanitizers.** LLVM 19 ASan on the game and packaged runtime completed four B presses and 160 RTX frames. With leak checking enabled, baseline and candidate both exited 1 with 5584 bytes in three allocations. Both caller PCs map to libnvidia-glcore.so.615.71.09. Both hardware TSan executables exited 66 before the first presented frame with the same fatal signal. Both software TSan executables with two llvmpipe raster workers reported the same mutex race in Mesa libvulkan_lvp.so at +0x27d2fc. The candidate with LP_NUM_THREADS=0 completed under TSan on software Mesa 22.3.6 llvmpipe (LLVM 15.0.6) with four changes, 160 frames and a full 720 × 450 pixel match. No suppression was used. The link maps, inlined handler instrumentation, module maps, statuses and logs are in san/. The first instrumentation audit searched for a standalone function after the optimizer had inlined it. The successful audit inspected run_window_frames. Tower source-level UBSan and instrumentation inside third-party libraries remain open. The GFXReconstruct/validation version predates the latest-ready device extension and warned about its pNext on both builds. The checked live traces establish core call arguments and completion. Native Windows, Wayland B and physical scanout remain unqualified.

## Source and reproduction

The assigned base is 8dc7929c369b08ee64365da95f6e90e29da3d3eb. Local merge 8396eb31 includes the verified 38f34f96 bundle tip 9e44cd22. The feature commits are abc0e689 and 16ed006f. The tested build source is 16ed006f8000f99794ad4f5444d3ee9a317c91bc, tree c639a9b39eafb2b100bade69e2dab0d4c8cb1416. The journal-only handoff tip is d8c8ebf5e3b01f16819286c0613e9780ff76a269. The local branch is rendering/live-window-border. source.bundle declares its two public prerequisites in bundle-verification.log. live-border.patch contains the scoped change on top of the 38f34f96 window closure. The final fetch identified a journal-only public successor 56aef337. Git merge-tree reports a clean merge. The rendering manager owns publication and integration review.

The input manifest, both producer SHA-256 receipts, required Win64 member, all 311 producer evidence digests and 127 package digests verified. The 40 build-closure Tower blobs match the tested Git tree. The 41st input is the packaged runtime IR. build-blobs.txt identifies each file. In addition to the whole-shader image check, the retained 2 × 2 RGBA8 controls passed pitch 12, guard bytes and short pitch, span and source rejection. The two fixture paths are absent at a580e70a. Their recovered 6d84c61a Git blobs and retained SHA-256 digests agree. oracle/guards.log contains the exact bytes.

On Linux x64 with the dependencies in the package, reproduce the runnable build and shader launch with the following commands. The clean rebuild reproduced window SHA-256 3cb29267d5091fb5ccfe31adaadd48812b6787e048411892ef30d4679e6445b5 and completed a 60-frame ordinary launch.

~~~sh
tar xf tower-window-linux-x64.tar.gz
cd 'Tower shaders'
sha256sum --quiet -c SHA256SUMS
PATH=/usr/lib/llvm-19/bin:$PATH ./rebuild_window
sha256sum --quiet -c SHA256SUMS
./open_fragment --undecorated
~~~

For offline evidence verification, use Bash, jq, rg, Netpbm and GFXReconstruct 0.9.18 on PATH. From the extracted packet run the following commands.

~~~sh
sha256sum --quiet -c SHA256SUMS
bash commands/audit.sh > audit.replayed
cmp phase-audit.log audit.replayed
~~~

For host replay use a private BORDER_ROOT with run/, base/, build/ and sdk/. Extract the verified original 38f34f96 package into base/ and this packet's package into build/. Extract the Debian packages listed in debs.sha256 into sdk/. Link its missing Scrt1.o, libc.so.6 and libatomic.so.1 from the matching system library directory. Copy commands/ and oracle/ into a fresh evidence/ under BORDER_ROOT. Set BORDER_ENV to its absolute commands/env path. Use free private display numbers. The following are the host runs, with the negative WM configuration isolated on a second screen. The display script exits on the indicated stop file. The original primary server used the same flags with the local RFB socket named framebuffer. san-suite.sh returns failure when a sanitizer exits nonzero and records each individual run in san/results.

~~~sh
cd "$BORDER_ROOT/evidence"
bash commands/display.sh & normal=$!
BORDER_DISPLAY=:164 bash commands/display.sh deny & denial=$!
# Wait for wmctrl -m on each private display before running.
bash commands/live.sh baseline
bash commands/live.sh decorated
bash commands/live.sh borderless --undecorated
BORDER_DISPLAY=:164 bash commands/refused.sh
bash commands/guards.sh
bash commands/bench.sh
bash commands/oracle.sh
bash commands/san-build.sh
bash commands/san-suite.sh
touch "$BORDER_ROOT/run/stop.163" "$BORDER_ROOT/run/stop.164"
wait "$normal" "$denial"
~~~
