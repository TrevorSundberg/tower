#### Selecting a listed timing from the relocated Linux castle

Rendering worker 10, job `80252667-3876-4de3-8ece-5b7302cd7a24`, tested the
ordinary castle archive from public source `b111f81d2c38e57f621a60f6930fabac9701998e`.
The mode-list producer packet from job `2c6687aa-f188-445e-85ba-cd7fb76d8687`
matched its manifest (434,514 bytes, SHA-256
`fbfdd6bcc0b653c22f17fcf32ac7f5e19dbb831d70904f1b72cc87070a27fb63`).
The manifest listed no individual required members. The earlier archive in
Git and its commit-pinned download both matched
`b6ea92cce51b12a91f20e74f3f84d36283c25564ac6009deb7c943945b03b5f5`.

The checked-in bootstrap and Debian LLVM 19.1.7 rebuilt the producer's
`769f37b7` executable byte for byte. Building from an export of `b111f81d`
gave a different executable. The castle imports `shader_vertex_color/vertex_input.tower`,
which changed between those commits. The executable diff contained 12 changed
bytes, all in six immediate arguments to `tower_trap`. The build from the
assigned checkout `9a09968f` matched the public `b111f81d` build exactly.
The first compile attempt lacked libLLVM.so.19.1. The completed builds used
a private extracted Debian tool and library directory, one Tower compile worker,
the public runtime IR, and the documented `--emit object` and
`--link-executable` commands. [Reproduction and release hashes](../scaffolding/examples/linux_window/README.md#reproduce-the-linux-game-archive)

The archive is 1,295,842 bytes, SHA-256
`811fca8f1d3d118c1fd9646460ae22fcb64358e4298e7297cff8aa1a99b4114d`.
The recipe checks the earlier archive and new executable, keeps the original
relative launcher, SDL and notices, and lists the new ELF's libatomic.so.1
dependency. All 16 file hashes passed after moving the extracted directory
to `Relocated castle`. Live mappings and file hashes identified the executable
(`260958436e72cd134dfe1b92147870cab855ea1d6a375d270286f2f548dbe664`) and SDL
(`a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf`)
on both desktops. Repackaging under two caller umasks produced identical
archives. Attempts to use the older producer executable or overwrite the
prior download failed with exit 1.

Each run used `./open --list-display-modes` followed by an exact offer
from its output and `--frames 240`. Both lists matched the producer's lists.
Both games reported exclusive mode 3, FIFO and 240 presented frames, then
exited 0. XRandR and wl_output matched the pre-launch desktop readings
during the run and after exit.

| Desktop and Vulkan device | Selected offer | Native virtual output | Presented drawable |
| --- | --- | --- | --- |
| TigerVNC 1.12 / Openbox, Xlib, NVIDIA GeForce RTX 5060 Ti, driver 570.169 | `--exclusive 1280 800 61440000 1024000` (13 offers) | 1280×800 at 60 Hz | 1280×800 |
| Weston 10.0.1 headless / Pixman, native Wayland, Mesa 22.3.6 llvmpipe (LLVM 15.0.6) | `--exclusive 800 600 60000 1000` (7 offers) | 1280×800 at 60 Hz | 800×600 |

GraphicsMagick captured the X11 root and Weston screenshooter captured
the Wayland output. On each, (640,400) was white and (250,100) was RGB
(32,159,191). All 1,024,000 decoded RGB pixels per backend matched the
corresponding producer capture. Their RGB SHA-256s were
`9cd42d2b0a5ae6a7d9e6225b30471bb1d666ec80c919dcd80cb07bb7f217a31f`
(X11) and `86170d8b34b33c9624f544166522a92bd1c246b1436dfe50ff12ae372959eaa8`
(Wayland). Forcing the NVIDIA ICD on Weston returned VK_ERROR_OUT_OF_HOST_MEMORY
at surface creation, exit 1. Physical scanout and hardware Wayland presentation
remain unverified.

Both backends rejected an unavailable 1×1 timing with status 1. TigerVNC
also refused a listed noncurrent 800×600 mode with its desktop-restoration
diagnostic. A separate X11 run used B, Alt+Enter, Alt+Enter, B and reported
modes 0, 1, 2, 1, 0. X11 frame extents returned to 1/1/20/5 and the
720×450 client completed 480 frames. A first observer missed a mode update
with redirected stdout. Line-buffered output exposed each transition.
Stopping the private Weston after the first present produced
`wayland_display_error=32` and exit 1.

The package recipe ran on Debian 12, AMD EPYC 7302, 32 visible CPUs with a
15.36 CPU quota. After one warm-up, three serial runs on identical inputs
each took 0.31 s wall, 0.32–0.33 s user plus system CPU and at most 3,096 KiB
peak RSS. These measurements cover archive construction. Game and compiler
source are unchanged by this packaging work. Main/Pages integration, hosted
download hash and Jenkins revision are for the rendering manager to verify.


Review commit df30469df648b8fd31b07dd3dd26a7fe3ab0f8b3 is based on public
694d414666e033ec24efc89134b4d2d9f9d75da3. The worktree was initially
9a09968ff77869540435ccd29ca764e3e32a11bc. After rebasing, the same build
reproduced both b111f81d products. Two Tower display policy tests passed.
A fresh package matched the committed Git blob, its extracted manifest passed,
and SDL dummy reported zero exclusive offers. Both desktop checks apply to
these identical archive bytes. Publication belongs to the rendering manager.

The complete release is tower-vulkan-window-b111f81d-linux-x64.tar.gz.
review.bundle contains the packaging commit and requires its public parent.
post-rebase.log records the final build, tests and extraction. session.env,
qualify.sh and controls.sh record the display environment and launch/capture
commands. The check ran separately for the NVIDIA X11 ICD and the Mesa
Wayland ICD. Compare the supplied producer captures with x11.png and
wayland.png using GraphicsMagick convert -depth 8 rgb:FILE.

TigerVNC used :152, -geometry 1280x800 -depth 24 -rfbport -1 -nolisten tcp
and private Xauthority. Openbox ran with --sm-disable. Weston ran
--backend=headless-backend.so --shell=desktop-shell.so --use-pixman
--width=1280 --height=800 --idle-time=0 --debug --socket=castle-wl with the
included weston.ini. A private runtime directory was inherited as fd 9.
The launcher chose its desktop backend and supplied its own SDL path.
A private LD_LIBRARY_PATH supplied missing Debian system libraries. Each
run used its explicit ICD. The Mesa run used LP_NUM_THREADS=2 and
SDL_VIDEO_WAYLAND_ALLOW_LIBDECOR=0. See apt-plan.txt for package versions.
