# Universal Mac generated draw for rendering review

Assignment 974ec782-f74f-4809-8648-620fa45a9793, host 4. The deliverable
is Tower-Shader-Window-macOS-universal.tar.gz, 6,359,007 bytes, SHA-256
74ed2206547d1036cf99e232babcf1e81feccca6bd5e97723d7012987f80db77.
The universal executable is 282,512 bytes, SHA-256
a8b51fa8ade2d7216ab4d7f282c2e6f9d3944f00367ee9cb50261734e817f5d0.

The initial patch starts at assigned public Tower
495b697d3c538cc5973e3c2e0eb6737586b62e6d and resulted in 215a9bb9.
Source 1fbbab1cad84ae5348930ded381897c38f65a1e1 incorporates the shared
build and checker from public ad792bb4632c00927a3107fa9b7a9bef5edae5dd.
Local review tip d8b5c9dc320f8e7dc74422e00fdd72abba6f8bce incorporates
public 00d8346bd21d163fdec0f4d866f7c127605ef037 and the journal entry.
A second fresh package on that tree matched the integrated archive. Both
shared checker entry points compiled. The original Win64 sources and its
published evidence are available on public main. Its checker’s COFF header
is in win-checker.log. Publication and CI belong to the receiving manager.

Verify and inspect on Linux in this packet directory.

```sh
sha256sum -c --quiet SHA256SUMS
tar -xf Tower-Shader-Window-macOS-universal.tar.gz
(cd 'Tower Vulkan Window.app' && sha256sum -c --quiet ../app-files.sha256)
```

From a Tower clone containing public 00d8346b, set P to this packet's
absolute directory and inspect the review delta.

```sh
git bundle verify "$P/handoff.bundle"
git fetch "$P/handoff.bundle" refs/heads/macos-generated-indirect-window
git diff --stat 00d8346b FETCH_HEAD
```

LAUNCH.md contains the public build, Finder launch, external-directory
capture and native verification commands. qualification.md records the
protocol, observations, timings and platform limits. The public fetch
script verifies the original archives. The checked-in bootstrap, public
release inputs and adjacent build/native compiler resources are sufficient.
Use a new output directory for a cold replay. The archive preserves SDL
symlinks and vendor signatures and is sealed ad hoc.

Raw evidence includes the eight Mach-O load-command reports, symbol binds
and exports, code page and resource checks, all module disassemblies, both
Ninja link and object depfiles, the per-file touch tests, source and input
hashes, compiler and package logs, and the independent CPU fixture replay.
The Linux-only control capture is named linux-control.frames.bin. Its
11,372,952 bytes matched the shared Linux example. The failures in
control-missing-gbm.log, linux-asan.log and linux-tsan.log are retained.
The address-only rerun and the CPU checker's leak-enabled run passed.
An optional host `file` utility was absent. LLVM readobj identified the
Win64 object. Integration used a per-command worker author identity after
Git declined an unspecified author. A final flattening rebase attempt was
aborted. The recorded tip contains the checked public head as an ancestor.

The Linux host had no authorized native Mac. Obtain actual Mac device and
driver identity, dyld/ICD selection, Apple signature verification, Finder
and fullscreen behavior, and the 12 guarded Metal-backed swapchain captures
using LAUNCH.md. No Mac hardware timing or pixel result is present.
