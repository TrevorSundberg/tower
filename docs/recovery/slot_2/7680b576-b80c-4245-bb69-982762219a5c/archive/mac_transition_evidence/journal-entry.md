### Apple silicon interactive window observer on host 2

Assignment 7680b576 prepared observer source
`debb5ffcbe350085ac53adfaf38246ede7510a4b` on the assigned
`316d9e18` base. Host 2 runs Debian 12 x86-64. It has no macOS guest,
WindowServer or Apple SDK. The new eight-minute job runs on a push of the
observer to main and reuses the universal app from run 46290105970 on one
`macos-15` guest. Native interactive results are pending manager publication.
[Commands, expected observations and report contents](../scaffolding/examples/macos_window/README.md#check-the-interactive-window-on-apple-silicon)

**Verified inputs.** GitHub listed artifact 15321333264 at ZIP SHA-256
`878faf455f150ddfa951ada03925b992274820a2c86e05525e24651203308caa`.
The anonymous GitHub REST ZIP request returned HTTP 401. The public download
of the same ZIP via nightly.link matched GitHub's digest. The inner tar matched
`f32d9067c7a933774af57c9c144527280e04ecc82e0889aa8bf21f8f472d3b33`,
app source `0690ca24`, and compiler source `dcd640ac`.
`llvm-lipo-19` verified both slices. The bundled Finder triangle and
two-color fragment sources matched the corresponding Git blobs. The SPIR-V
hashes were `3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7`
and `419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70`.
[Original workflow and artifacts](https://github.com/TrevorSundberg/tower/actions/runs/46290105970)

The earlier ARM report ZIP matched
`47a61fa3cf2c5f1128c52ab62dfe0425dc6bb283c5afddb38775fc2581b79803`.
Its generated draw ran on macOS 15.8.2 (24H232), Darwin 24.6.0 arm64,
Cocoa, Apple Paravirtual device 0, UUID
`0000106b0f0802050000000000000000`, MoltenVK 1.4.2, graphics/present
family 0. Its display profiler returned zero without listing a display.
That process used the fixture's single-density drawable. Interactive
display scale, input permission and restoration remain unmeasured.

**What the new job checks.** The ordinary high-density window runs with
`--adapter 0 --push-colors 2643169 5941784`. A second launch adds
`--undecorated`. Quartz targets the game PID and the observer requires one
foreground window ID across plain Return, Option+Return, a repeat while
Return stays down, and a fresh press after release. SDL's queued event log
must confirm delivery, modifiers and repeat. AppKit supplies screen scale
and titled-frame metrics. The job checks the outer geometry against the
live drawable and requires changing shader colors in window captures at
all five phases. Each launch retains application and observer exits. Missing
screen or input permission yields a failed check with partial evidence.
Physical scanout, hardware key repeat and mixed-density physical displays
require a local display session. [SDL Cocoa keyboard source](https://github.com/libsdl-org/SDL/blob/release-3.2.24/src/video/cocoa/SDL_cocoakeyboard.m)

**Host 2 rehearsal.** The published Linux x64 bootstrap `7430bdb3` at
one job reproduced the 8,320-byte ARM64 observer object, SHA-256
`697dcb95436b6caf1c930bb2d0dd337296421931f4f947796c16d52a84c057f0`.
The evidence directory contains `replay.tower`, `rehearse.sh`,
`check_inputs.sh` and `check_asan.sh`. Run the shell scripts from the
source checkout. With a scripted foreign boundary the Linux observer
accepted both complete sequences. It rejected all eleven controls covering
extra repeat transitions, displaced client, missing decoration, stale
color, incorrect blue, scaled image, changed window ID, missing display,
denied input/capture and missing SDL key receipt. LLVM 19 ASan with leak
checking gave the same thirteen exit statuses. This is serial observer
coverage. Native Cocoa execution and instrumentation remain open. The
bootstrap provides no source-level Tower UBSan check.

The normal compile-and-replay invocation on a Ryzen 5 3600, 12 logical CPUs,
took 1.10 s wall, 0.86 s user and 0.24 s system, peak RSS 100,764 KiB.
This includes three object compilations, linking and the synthetic cases.
The job changes no rendering code and makes no GPU timing comparison.
Early rehearsal attempts used a reserved helper name and compiled mutable
fixture globals as a library. The final fixture compiles as a program.
The sanitizer tool required its selected Tower runtime functions at link.
The bootstrap rejected a trial shader-stage compile, so shader identity
was verified against the received sealed bytes and public source.
Workflow lint and shell syntax checks passed. Host 2 did not dispatch
or publish a job.

