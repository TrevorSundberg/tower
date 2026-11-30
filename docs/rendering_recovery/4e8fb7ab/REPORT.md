# Live resolution change on the packaged Linux castle

**Pass.** On shared-pool host 4, a private Sway 1.10.1 headless output changed from 640×400 to 912×517 and back to 640×400 while the same castle was already rendering in desktop fullscreen. All three timings were 60,000 mHz at scale 1, normal transform. The compositor accepted both IPC requests. Two captures at every stage showed different source-correct frames. The desktop returned after each normal game exit.

## Inputs and execution

Assignment 4e8fb7ab-fe79-4daf-80bc-3fe6ae6d6082. Read-only checkout at eedfe542c04efb8ff1a6a097dc4caca2fdf036a6. The tested source is b111f81d2c38e57f621a60f6930fabac9701998e. The 1,295,842-byte archive in the checkout matches Git blob 7a6356399ec622befa5807fa984ffeb7bab8bea4 in published commit 2da1b593d4ed5d143135afca957589753b2c3250, SHA-256 811fca8f1d3d118c1fd9646460ae22fcb64358e4298e7297cff8aa1a99b4114d. The current README also links a newer startup-display build. All runs here used the specified earlier download.

The sole declared input had an empty required-member map. Its 36,947-byte archive matched receipt version 7e5dd3844b08d4c9d4768ce08c72b08f and SHA-256 cbd907b647b4c7a13f7e0221f15e3d524fb57861b21444b90ff64aa615e9840d. All 57 member checks passed. The packet's retained 640×400 hardware run used a launch-time exclusive selection. It supplies the compositor recipe, executable identity and two reference captures. The new observations start with a mapped, visibly rendering desktop-fullscreen client on a single private output.

The private relocation passed all 16 installed checks. Both completed runs mapped the packaged SDL and executed the qualified ELF. Process executable SHA-256 was 260958436e72cd134dfe1b92147870cab855ea1d6a375d270286f2f548dbe664, SDL a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf. Sway, swaymsg and grim matched the input's executable hashes. Debian package hashes and restore commands are enclosed.

Host 4 used the NVIDIA GeForce RTX 3060 Laptop GPU, driver 615.71.09, device UUID ede38fa85d359c56d65f1daa39181f4c. Sway used wlroots 0.18.2, the headless backend, NVIDIA GBM on /dev/dri/renderD129 and GLES2. The game used SDL 3.2.24 native Wayland, VK_KHR_wayland_surface, hardware device 0, queue family 0, RGBA8 UNORM and FIFO. host.txt records CPU and concurrency. No performance measurement was made.

## Fullscreen observations

The controls were issued through a socket discovered only in the newly created private runtime, with DISPLAY unset. Both game instances were launched from an external directory using their relocated launcher. The client had already reported its first presented frame and displayed both castle phases before the first mode command. Only the mode of HEADLESS-1 was set. Its IPC ID stayed 3.

    "Relocated castle/open" --desktop --frames 1080
    swaymsg -r 'output HEADLESS-1 mode --custom 912x517@60Hz'
    swaymsg -r 'output HEADLESS-1 mode --custom 640x400@60Hz'

| Stage | Output, focused fullscreen client and acquired chain | White pixels | Background pixels | Successful acquires and matching presents in the trace |
| --- | --- | ---: | ---: | ---: |
| Initial | 640×400 | 25,688 | 230,312 | 114 |
| Changed | 912×517 | 43,928 | 427,576 | 96 |
| Restored | 640×400 | 25,688 | 230,312 | 870 |

In each run the Sway fullscreen mode stayed 1 at every sampled stage, with the client and container both at (0,0). The traced PID was 3611050, start tick 136235333, Sway node 5. The unlayered repeat used PID 3612717, start tick 136240464 and node 5 in its own compositor instance. Each process retained its identity across both changes. The protocol trace created one xdg_surface@36 and one xdg_toplevel@33 on wl_surface@3. The original wl_output@28 announced all three modes and scale 1 each time. wl_surface@3 continued attaching and committing buffers. Its frame-collection intervals contain 88, 81 and 77 commits. All three surface roles were destroyed during final teardown.

GFXReconstruct recorded one Wayland Vulkan surface (trace handle 2), also used by every swapchain. The additional first 720×450 acquire/present mapped the window before fullscreen. All 1,081 acquire calls returned VK_SUCCESS. Every corresponding present referred to the same chain and acquired image index. At the three fullscreen stages, respectively 102, 85 and 858 presents returned VK_SUCCESS. The remaining 12, 11 and 12 returned VK_SUBOPTIMAL_KHR. The program recreated chains, including same-sized replacements. The trace kept their creation extents, handles and statuses. wsi-phases.json groups them in chronological order. Both games counted 1,080 fullscreen frames and returned 0.

verify.sh reads the 7×9 mask from the published Tower game, quantizes the source clear colors to RGB (32,159,191) and (223,96,32), and constructs both complete expected frames at each extent with Netpbm. Tile sizes were 26 at (229,83) and 34 at (337,105). The same calculation first reproduced the retained 1280×800 X11 producer RGB (SHA-256 9cd42d2b0a5ae6a7d9e6225b30471bb1d666ec80c919dcd80cb07bb7f217a31f) and the prior job's 640×400 capture. Each of the twelve new captures then matched one complete expected image byte for byte. The second capture at each stage matched the opposite phase. This checks fresh visible content past the return to the original geometry, including the re-centered tile boundaries. verify.log has all decoded PPM hashes.

After each game exited, the output JSON and complete desktop PNG were byte-identical to their pre-launch copies. Both workspace node lists were empty and focus and geometry matched. The only normalized tree field was the workspace representation (null before, H[] after). Both private runtimes drained.

## Observer failures and limits

* In the first attempt the game and compositor reached 913×517. Grim 1.4.0 failed to capture that odd-width image. Pixman reported a row-stride alignment error. The observer stopped with status 1 and terminated that run. Its commands and raw results are in stride-attempt/. It supplies no pixel verdict at width 913.
* In the completed traced run, after the game exited 0 and the desktop was captured, swaymsg exit lost its reply. The observer cleanup also sent SIGTERM while Sway was shutting down. Sway ended on SIGSEGV (139), observer 1. The trace, game exit and desktop capture precede that failure. The ordinary repeat used the producer's single SIGTERM cleanup, obtained the same game and pixel results, and both Sway and its observer exited 0.
* Sway emitted headless DRM FD diagnostics, also present in the prior recipe. GFXReconstruct 0.9.18 warned that an unrecognized pNext type 1000361000 was omitted. The evidence uses recorded WSI calls and actual compositor captures. Replay fidelity, physical scanout, monitor timing and performance were outside the check. The ordinary repeat disabled the capture layer and Wayland debug logging.
* No reproducible Tower defect was observed. The checkout stayed clean. Source changes, builds, browser checks, CI and publication were outside this package review.

## Reproduction and offline inspection

From the assigned revision, with this evidence extracted to a new private directory, the following setup uses a new scratch root. restore.sh expects the named shared-memory directory on a host with a matching Debian base, NVIDIA node and ICD. The two run scripts contain the full launch environments, IPC calls, observation points and cleanup. Save any prior evidence separately before replay, since the scripts write logs to their run directories.

    f=playground/examples/downloads/tower-vulkan-window-b111f81d-linux-x64.tar.gz
    echo "811fca8f1d3d118c1fd9646460ae22fcb64358e4298e7297cff8aa1a99b4114d  $f" | sha256sum -c
    b=/tmp/castle-4e8fb7ab
    r=/dev/shm/castle-4e8fb7ab
    mkdir -m700 "$b" "$r"
    mkdir -m700 "$b"/{e,prior,modern,book,unpack,runtime,external} "$r"/{modern,book,cache,lists,lists/partial}
    tar -xzf /path/to/sealed-evidence.tar.gz -C "$b/e"
    (cd "$b/e" && sha256sum -c SHA256SUMS)
    tar -xzf "$b/e/input-5a68eddc.tar.gz" -C "$b/prior"
    (cd "$b/prior" && sha256sum -c SHA256SUMS)
    tar -xzf "$f" -C "$b/unpack"
    mv "$b/unpack/tower-vulkan-window" "$b/Relocated castle"
    (cd "$b/Relocated castle" && sha256sum -c SHA256SUMS)
    bash "$b/e/restore.sh" "$b"
    # Offline comparison of retained runs
    bash "$b/e/verify.sh" "$b"
    bash "$b/e/verify-trace.sh" "$b"
    # Fresh observations in a separate copy, after the offline comparisons
    bash "$b/e/run.sh" "$b"
    bash "$b/e/ordinary/run.sh" "$b"

verify-trace.sh compares captured calls and the JSONL extracted from this specific archived trace. Its object IDs, PIDs and phase counts are evidence for that capture. For a fresh run, convert its own game.gfxr with gfxrecon-convert and identify its objects from that capture's create records. No compiler or browser is needed.
