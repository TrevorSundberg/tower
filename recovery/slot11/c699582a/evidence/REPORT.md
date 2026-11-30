### Cocoa borderless client restoration candidate

Assignment `c699582a-9956-49dc-8b80-9a3af7e3fd21`, host 11. The
observer at `3068323a` measured the sealed game from `0690ca24` on a
1024×768, 1× Apple Virtual display. WindowServer ID 45 returned to
(152,112) 720×478 from (152,140) 720×450 on the same display. Its Vulkan
drawable gained the same 28 rows. Decorated ID 23 retained its outer
(152,112) 720×478 and 720×450 client. GitHub identifies artifact
15325315236 by SHA-256
`71670c88722cb99e6355ae7b31b37caa8e5b60261a9f7e976a51673b5f8eb9f5`.
Host 11 verified the public receipt, the manager's published observations
at `7117299c`, and the reproducible observer object. The archive download
endpoint required authentication. [Native job](https://github.com/TrevorSundberg/tower/actions/runs/46298115348/job/141456626332)

In SDL 3.2.24 the Cocoa desktop Space path sends `toggleFullScreen:`.
`windowWillEnterFullScreen:` sets a titled, resizable style even on a
borderless NSWindow. On exit `windowDidExitFullScreen:` sets the
floating style mask and only sends `setContentSize:` and
`setFrameOrigin:` for pending operations. It then reports a move and a
resize using `contentRectForFrameRect:`. Tower synchronizes fullscreen
exit and requests the original border style. SDL skips the border setter
when its flag already matches. These source operations and the measured
title inset explain the candidate fix. The baseline has no AppKit method
trace. [Pinned Cocoa implementation](https://github.com/libsdl-org/SDL/blob/a8589a84226a6202831a3d49ff4edda4acab9acd/src/video/cocoa/SDL_cocoawindow.m#L1372-L1559)
[SDL border flag check](https://github.com/libsdl-org/SDL/blob/a8589a84226a6202831a3d49ff4edda4acab9acd/src/video/SDL_video.c#L2972-L2988)

On public main `884c372a` the interactive frame loop saves the live SDL
client in logical points immediately before leaving a floating Cocoa
borderless window. After the synchronized return, on the same output, it
sets the size and then the position. Cocoa constructs the complete frame
from the content size during the first call. The second sets the origin
using the resulting height. The owner clears the saved display on removal
and takes a fresh snapshot on each entry. Maximized, minimized, decorated
and other video drivers retain SDL's placement policy. The Wayland remap
still belongs to the original output-removal path.

The existing macos_window workflow packages the checked-out application
with compiler `dcd640ac`. Its arm64 job now links a second executable on
the Mac from that run's sample and runtime objects and seals the bundle.
The job records both executable hashes, the object manifest, the compiler
and application refs and the Apple toolchain. A geometry observer follows
one foreground window and compares WindowServer ID, display and frame,
client rectangle in points, and Vulkan swapchain extent across subsequent
presentations. It requires two cycles per floating style, then a top-left
Quartz drag that changes both borderless size and position, and two more
cycles from that new rectangle. It exercises both the native link and the
packaged universal executable. The sealed baseline's independent repeat
and color checks continue in their own workflow.

Host 11 rebuilt the pinned compiler from its public bootstrap with
`bash playground/scripts/build-native.sh`, clang/LLVM 19.1.7, two build
lanes and one Tower worker. The DMG, SDK, libSystem stub, extractor and
signer checksums passed. `fetch_inputs.sh` and `package.sh` regenerated
all shaders, CPU fixtures and both slices. Local universal archive
SHA-256 was `fd55eb2c65d9325f0af5ebfacfe77142224d1211b590387a0f82db59dbb5b93a`.
Its executable was `e3de1d3bf22925494ac8fc61b20510c3c0a84192ef1b4d76156c0a1e46da2c7b`.
The arm64 depfile names the edited owner. Both the predecessor observer
and the new arm64 geometry observer compiled. The Win64 entry emitted
an AMD64 COFF object. Native Windows execution remains open for this tree.

On the same Xeon E5-2699 v4 Linux host, a private 1024×768 TigerVNC and
Openbox session ran one process at a time. The Quadro RTX 6000 selected
Vulkan driver 615.71.10, UUID `26f60f6cead65faf0253a959b2e93a2d`.
Both base and candidate completed two cycles per style at 720×450 and
again at 511×293. The XID, X11 client bounds, frame extents and swapchain
dimensions matched on each return. This checks geometry. No pixel or GPU
timing claim follows from it. Single-worker compilation of the same macOS
bundle entry with the checked bootstrap took 2.05/2.41 s wall at the base
and 2.07/2.01 s at the candidate (two successive compilations, warm
filesystem). User/system seconds were 1.92/0.13 and 2.24/0.17 at the base,
1.93/0.14 and 1.88/0.12 at the candidate. Peak RSS was 189576/189892 and
190256/189212 KiB respectively. The placement snapshot uses stack storage.

The Linux sanitizer build instrumented the frame loop in the normal app.
Both styles completed their geometry transitions under ASan. LeakSanitizer
failed at shutdown with 55,840 bytes in 30 allocations, also seen in the
base control. Captured process maps locate both allocation callers in
`libnvidia-glcore.so.615.71.10` at offsets 0x9e74f1 and 0x9e77ad.
TSan failed after Vulkan device selection on the candidate with a nested
SEGV. The base TSan launch failed at the host personality check before
guest execution. Source UBSan and instrumented Cocoa execution remain
unavailable. The handoff includes the failed link attempts, diagnostics,
manifests and run logs.

Host 11 has Linux x86-64 and no WindowServer. On manager publication
the workflow change triggers the existing macOS package and native jobs.
Manual invocation on the accepted main is
`gh workflow run macos_window.yml --repo TrevorSundberg/tower --ref main -f arm_adapter=0 -f intel_adapter=0`.
Read the four geometry exits and both executable identities in
`macos-window-arm64-report`. The worker made no publication. Native
restoration, the native signature checks, the live drag and multi-display
recovery remain open until observed.

### Handoff

Candidate 8b2a544e9ae2fde993e91a5c86d22edbfa6d56ee has public parent
884c372a7d94dbfb81fad29528b94b23ccb36e38. The host's original checkout
had 19 unpublished commits. The required initial pull conflicted on an
unrelated shader commit. After aborting that pull the worker used a
separate clone on main, fetched public main, and repeated the pull after
the local commit. The original main stayed at a26bba27. The compiler
checkout is dcd640ac37b163d1839406129ef1766ec4d32d09. A partial local
archive of that ref encountered a missing promised documentation blob.
A fresh shallow fetch of the exact public commit supplied the clean build.

From a Tower clone containing the public parent, validate and integrate
the bounded commit using the manager's normal release procedure.

```bash
sha256sum -c SHA256SUMS
git bundle verify candidate.bundle
git fetch ./candidate.bundle refs/heads/main
git cherry-pick 8b2a544e9ae2fde993e91a5c86d22edbfa6d56ee
```

Publication of the workflow change on main triggers the checks. Use the
manual dispatch above only if a push run needs to be started separately.
The run's app-source.txt must equal the accepted commit. Require both
native and universal style exits to be zero. Inspect each observer log
for two restored phases before the drag and two after it on borderless,
the measured rectangles and drawable sizes, and the same window and
display IDs. The two binaries have independent SHA-256 receipts. Keep
the generated-draw results and independent observer qualification visible
with their own outcomes.

For a logged-in arm64 Mac with GNU coreutils, the included local transport
can also run the same native link and WindowServer geometry checks from a
checkout of the exact candidate. Set packet to the absolute extracted
handoff directory. Run from the candidate repository root.

```bash
work=$(mktemp -d)
cp -R "$packet/transport" "$work/"
(cd "$packet" && shasum -a 256 -c transport/archive.sha256)
tar -xzf "$packet/Tower-Shader-Window-macOS-universal.tar.gz" -C "$work/transport"
export PATH="$(brew --prefix coreutils)/bin:$PATH"
scaffolding/examples/macos_window/check_geometry.sh "$work/transport" "$work/geometry-report"
```

The completed Linux native runs, compiler and target checks, release
inputs, source and executable identities, failed attempts and sanitizer
limits accompany this report. The worker compared the public GPU fixture
source hashes at 3dd5f11f, direct child of a580e70a, and the candidate
copies. No new claim about readback performance or pixels is made here.
