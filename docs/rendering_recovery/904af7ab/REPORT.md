# Universal macOS Tower window with per-draw colors

The macOS cross-build and Linux runtime acceptance checks passed on host 4.
The native Mac checks in LAUNCH.md remain open. Extract the archive, set
the absolute app path and launch from any working directory.

```sh
tar -xzf Tower-Shader-Window-macOS-universal.tar.gz
app="$PWD/Tower Vulkan Window.app"
cd /
"$app/Contents/MacOS/TowerVulkanWindow" --push-colors 2643169 5941784
```

## Integration and replay

The source commit is 64c32b313e8ebaff7c3bc5adf50c844892bb1cb8. The local
journal tip is 0195312cf2451a1c1ce53982bb6c39630ce7f23a.
handoff.bundle carries the three commits based at public Tower a580e70a.
macos-delta.patch contains only the implementation and guide change against
the reconstructed desktop closure. journal.patch records the qualification
entry. The shared parser is the only changed source outside the Mac
packaging directory in the implementation diff. No upstream refs were published.

The receipt archives, all required members, the 66 candidate compiler/kit
hashes and the historical rendering fixtures were verified. inputs.json and
receipts/ retain producer provenance. reconstruct.patch contains the original
manager-provided source delta and runtime-source.tar.gz contains the final
50-file source closure. See identities.txt for the host and tool binaries,
frozen.sha256 for the exact sources, and slices/ for each architecture's
commands, depfiles and 41 resolved frontend inputs.

On Linux x64 with LLVM/LLD 19.1.7, rcodesign 0.29.0, Ninja, Python 3 and
GNU coreutils/tar, use the 24ab19cc and b9c95e4b member directories for
the two arguments below. The script checks the app archive and SDK stub
from the first producer, and the shader kit ZIP from the second. It then
builds and independently audits a fresh archive offline.

```sh
sha256sum -c --quiet SHA256SUMS
export PATH="/usr/lib/llvm-19/bin:$PATH"
bash rebuild.sh "$MAC_MEMBERS" "$WIN_MEMBERS" "$PWD/new replay"
```

The Linux execution and tracing commands are in linux-build.sh, capture.sh,
controls.sh and check-trace.sh. They use the assigned host setup preserved
in host-paths.sh. audit.sh, static.sh and relink.sh record the independent
Mach-O, resource and dependency tests. Raw GPU observations are in the XWD,
RGB, PNG and trace logs. The source and tool origins, coverage and measurements
below are the committed project journal entry.
### Bundled macOS fragment push selection on host 4

Assignment 904af7ab starts at a580e70a. The local baseline 1fcd7225
reconstructs the 49 sources from 24ab19cc runtime-source.tar.gz
(8757caa4b65c706e08790f825194afdd5f2efbe4a709242dc2d834aa8e631868).
The manager's patch bcfa07afb79b841bd760ff736ba999cb581015ea2e85294e9bc94b2c3ae08f8a
and b9c95e4b color_regions_push.tower reproduce the specified 4bf4d0dd desktop
inputs on 9157b967. All four required file hashes and both receipt archives
matched. The ordinary parser previously rejected implicit push shaders before
SDL could resolve the bundle, and the bundle entry discarded the parsed mode.
The parser now takes the bundle's fragment availability into account. The
launcher fills only missing module paths after parsing, preserving the chosen
layout, colors, and the working directory of explicit-path callers.

The delivered source is 64c32b313e8ebaff7c3bc5adf50c844892bb1cb8.
The Linux compiler in the verified b9c95e4b ZIP has digest
9de6c3853aba129927d9cb594e610bf7562d624f2f40fbc6994ba6273e3da2f3
(producer build 1ca69bf4, journal tip a7d3db5d). The three compiled
modules passed spirv-val for Vulkan 1.1. The 856-byte vertex and 532-byte
default fragment matched the prior Mac bundle. The 876-byte push fragment
matched the producer's bound module sh27, SHA-256
419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70.
Static qualification on Linux checked the signed universal executable and
three vendor binaries at both architectures. Both LC_MAIN addresses resolved
to bundle_main. All 30 SDL and 47 Vulkan imports per slice resolved. The
ICD, vendor binaries, framework links and notices matched the prior app.
The producer audit verified code-page hashes, both executable seals, 33 app
and 81 SDL resource records. Minimum macOS is 12.0.

The build and clean offline replay produced the same 6,322,992-byte archive,
SHA-256 6b634d0f2f42480570bb338f04918cca8c93a99833ddf952a7473724d60ba446.
Changing only the push shader in an isolated source copy changed its digest,
compiled and linked both entries once, and left both runtime objects clean.
The repeat reused both links. Restoring the source reproduced the archive.
Six individual linker-input touches on each architecture each caused one
relink followed by a clean invocation. The 41 entry depfile paths per CPU
matched the expected closure. A read-only producer source had exposed a
tar-mode difference on edit and restore. The packager now installs shader
sources with mode 0644. The replay extracted into a fresh directory.

The same generated Tower entry linked for Linux ran from / with SDL3
resolving a relocated executable/resource directory. X11 and NVIDIA
615.71.09 selected the discrete RTX 3060 Laptop GPU. The no-option
720×450 capture matched all 972000 prior CPU RGB bytes. Both 511×293
push captures matched all 449169 bytes of the respective accepted images.
In a 95-frame GDB run, the actual loader calls used one fragment range
(stage 16, offset 0, size 4). Each push preceded draw(3,1,0,0) on the
same command buffer. The pointed-to bytes were e1 54 28 00 for 90 draws,
then 18 aa 5a 00 for five. A default control had zero ranges, zero pushes
and three draws. A separate run presented 260 frames including an
Alt+Return transition to 1440×900 and back to the original window,
position and 511×293 extent. V selected immediate and then FIFO.
Missing and corrupt push resources exited 1, malformed, overflow,
duplicate, missing and unknown arguments exited 2, and caller-relative
explicit modules drew successfully with a damaged bundled fragment.
The ordinary desktop entry still rejected push colors without shaders.

Host 4 is an eight-core, 16-thread Ryzen 7 5800H running Debian 12 x86-64.
For the paired builds the NVIDIA desktop was available, Ninja and native
compilation used one job, the same b9c95e4b compiler/validator and LLVM
19.1.7 linked the same vendor assets, and each pair reused its own cache.
The baseline recipe adjusted only kit paths. Cold and warm wall/user/sys
seconds and peak RSS KiB were 4.47/3.66/0.85/165300 and
2.20/1.67/0.55/85576 before, 4.74/3.88/0.90/165924 and
2.49/1.93/0.59/85104 after (one sample each). Packaging still validates
and signs on reuse. Three 60-frame paired default launches produced
identical stdout, with median wall times of 1.29 seconds for each entry.
These are end-to-end launch and packaging measurements. GPU-only timings,
allocator retention and multi-worker scaling were unmeasured.

ASan completed 95 frames on NVIDIA with leak detection off and on software
llvmpipe with leak detection on. TSan had a container personality failure
on startup. A fixed-address NVIDIA retry encountered a fatal signal in
TSan, and the software retries produced no completed run. The evidence
preserves sanitizer exits, diagnostics, instrumentation and link maps.
The first X11 capture lacked a local xdotool dependency and succeeded after
extracting libxkbcommon0. The two historical readback sources match Git
3dd5f11f and the retained RGBA8 checksums. Their original Draw revision
is 36f61b4b312e41846742985bab4884f99f2c62ed. Those results are separate
from the window captures. This worker had no assigned native Mac.
Finder, native drawable pixels, Retina/fullscreen/VSync transitions,
real Mac resource refusals, Apple codesign verification, Gatekeeper and
source-level UBSan remain open. The manager owns publication.
