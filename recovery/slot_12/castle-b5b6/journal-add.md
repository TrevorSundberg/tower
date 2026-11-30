### Selected-output startup in the relocatable Linux castle

Host 12, rendering assignment `b5b6b539-3558-47d9-9783-2fdf4585a22c`.
The producer receipt `5a81305c` contained 2,524,684 bytes with SHA-256
`db955f45ae12e78526fb3865f6e5c2b82d1b110905a7eb3764043a630c30c8b1`.
The assignment manifest specified no per-member requirements. All 945 indexed
members verified. The executable in `./bin/tower_vulkan_window` came from
`ad2b4b0f93eeb95fabbcd442e1fe715f3e643006`, reachable from published
`1edfd314`. The package uses this reviewed executable and the versioned
`b63a32f8` download for SDL, launcher, dependency notes and licenses.

A clean source export from the producer commit reproduced both game.o
(`23b73e53dcd8b8ea0cc8903635e2ed33d3e557509f1f09cb301479621b41ed98`)
and the installed ELF byte for byte with the public bootstrap, LLVM 19.1.7,
one job and the host's extracted Debian development sysroot. A build from the
later integration `1edfd314` produced a different object (`635fed32`) and ELF
(`a92509b1`). That revision includes additional example source changes. The
versioned filename, package instructions and manifest identify the producer
revision. The internal 16-file inventory passed after extraction and relocation.
Only the game, its README and SHA256SUMS changed from the previous archive.
The launcher, dependency notes, SDL and all notices compared equal.
[Recipe, hashes and prerequisites](../scaffolding/examples/linux_window/README.md#reproduce-the-linux-game-archive)

The frozen comparisons used Debian 12 on an EPYC 7282, CPUs 0–31, cgroup
quota 15.36 CPUs. Each recipe had a warm-up and three serial warm runs
under umask 077. All four assemblies of each version reproduced its archive.
The old recipe took 0.35–0.36 s wall, 0.37 s CPU and up to 3,116 KiB RSS.
The new took 0.35–0.36 s wall, 0.36–0.38 s CPU and up to 3,092 KiB RSS.

Six alternating pairs launched the two extracted packages on fresh Sway 1.7
/ wlroots 0.15.1 headless Pixman compositors with warm files, llvmpipe
(Mesa 22.3.6, LLVM 15.0.6), LP_NUM_THREADS=1, adapter 0 and FIFO. Each
requested SDL display 1 at 1600×900, 60000/1000 Hz, with focus on display 2.
Each reported the grant, mode 3 and 36 counted frames. The observer captured
every presented compositor buffer through map. All five distinct compositions
across both arms matched the producer's decompressed XRGB8888 byte buffers.
The released primary changed on 6/42 presentations (one per launch,
34.2–35.9 ms); the corrected primary changed on 0/18. The first visible
secondary castle was the settled reference in all six corrected launches.
The old launcher took 1.17–1.20 s wall, 0.22–0.26 s CPU, peak 73,280 KiB;
the new took 0.96–0.98 s wall, 0.18–0.23 s CPU, peak 73,252 KiB. These
times include the observer. Each live process mapped the SDL in its package.

Windowed startup matched the whole castle mask at 720×450 (1×) and
1440×900 (2×). With focus on the secondary, selected exclusive on the 1×
primary also matched its full 1280×800 composition using the 800×600 offer.
At the native 1280×800 timing Sway used direct scanout and the observer missed
buffers. Repeating that timing with Sway's process-local `-D noscanout`
captured every presentation and the first castle matched the full mask.
For both fullscreen startup directions the other output retained its pixels.

Alt+Enter restored a decorated 720×450 logical client on the 2× output.
Moving it to the 1× output gave a 720×450 drawable. After a resize and
re-entry at the shared 800×600 timing, Alt+Enter restored the 507×266
client at its saved position. The secondary-only 1600×900 timing was refused
on re-entry on the primary, before another frame attachment. Both desktops
returned to their initial pixels. The independent X11 launcher test used
TigerVNC/Openbox and NVIDIA GeForce RTX 3090, driver 565.57.01, Xlib,
adapter 0. Windowed, desktop and exclusive launches each completed 120 frames.
Their cropped root captures matched the previous checked images byte for byte.
The listed timing and XRandR state were restored after exit. Physical scanout
and NVIDIA Wayland first-map capture were outside these runs.

The packaging fixture initially ran with an older packager that omitted
shader assets. Compiling the current Tower packager required including its
host module imports in the sparse checkout. The current binary passed both
packaging configurations. The producer's sanitizer runs cover the sealed
game source. This release changes package assembly and download checks.

During qualification, the live domain returned 404 for the download directory,
its index and the earlier castle, including a cache-busting request. The
live build receipt returned 200 at `e4e7bcb7`. The staged distribution is
the worker delivery. Publication, hosted verification and the Jenkins receipt
for the accepted changes belong to the rendering manager.
