# Bound-vertex fractional display acceptance

The two visible 64×32 frames match the independent Tower CPU images at DPR
1, 2, 2.625 and 1.375. The checked unit is one RGBA8 pixel in a lossless,
unscaled whole-surface PNG. Both frame bytes and the measured image extent
must agree. Matched-density X11 root captures independently pass for both
selections and the reselected original after a viewport resize.

Local source `8b8471c614f8f0e78e137600bca4ccea7423b8cc` has public parent
`8e032d12ba2095a6e5297b949113244fcab74e00` and tree
`9547397974561e36effb683e3665f76d55927777`. The initial clean reader
checkout was `5e1084a74434406eabe985fc3b632e4921a7a7e9`. The bounded
source.bundle SHA-256 is
`cdfa3bdf7fdcf2616395644e87c0c0a8272eb923f7e2afe17084bd62142caa31`.
The parent supplies the prerequisite for bundle verification and fetch.
The shared checkout retained its pre-existing edit. No public refs changed.

## What differed

| Profile at scale one | Before, unequal Original / Swapped | After, unequal Original / Swapped |
| --- | ---: | ---: |
| Desktop, 1 | 0 / 0 | 0 / 0 |
| Pixel 7, 2 | 0 / 0 | 0 / 0 |
| Pixel 7, 2.625 | 243 / 243 | 0 / 0 |
| Pixel 7, 1.375 | 148 / 148 | 0 / 0 |

The received archive SHA-256 is
`778345b9e1c0eb7cacc6d2c038fcc23ac59783acb9a01468faaf5a4097f09c62`.
All 361 indexed files verified. Both confirmed 2.625 crops independently
recropped at (84,231) matched the new failing crops byte for byte. In
both cases the 95 pixels in the last row or column were white. Mapped
original and swapped remained 8192 bytes each and had SHA-256
`dbd33a51a2f6a24bea0dbbf5c6c1192dd4cb03f94a1a751d38bb8b8aa359272c` and
`7f2612ae3fee4edad654a581446daece2988e6a118bf4ee0f1e84016bbf05233`.

At stock initial mobile scale 0.4010204, innerWidth was 980 and the
canvas occupied about 26×13 emulated device pixels. At controlled scale
one the original CSS rect was (32,88,24.375,12.1875), with zero visual
viewport offset. The backing texture was 64×32. On the 1× host the
untransformed device content box was already 24×12. A native 393×851 CDP
capture and a separate direct X11 root capture agreed on that 24×12
rectangle and its pixels. The 1032×2234 emulated-device screenshot had
a 63×31 visible region. Nearest filtering changed the number of errors
to 127 but left the 95 missing edge pixels. A viewport tag alone and
translateZ(0) alone each left 243. A top-left inverse-DPR transform on
the intrinsic canvas alone gave zero at the *original* coordinates.

The final page also requests device-width/initial-scale=1. Its heading
wraps, giving (32,128) CSS and a new crop origin (84,336) at DPR 2.625.
The reciprocal transform acts on a 64×32 layout rectangle. A figure
reserves the scaled height. A synchronous density-change hook updates
the transform before the presenter measures. The new stock viewport,
controlled scale, both buttons and the resized page all give exact
device pixels. A live 2.625→1.375 change on the same document passes.
On a compositor launched at 2.625 the corrected device content box
*before the transform* is 168×84 and its effective presented extent is
64×32. Keeping that distinction matters when reading ResizeObserver.

The 1× X11 desktop still has one physical pixel per desktop CSS pixel
when previewing a higher-density phone. Its reduced on-screen preview is
recorded separately. The matching-density launch places the emulated
device pixels onto the desktop one for one. X11 sampling used a full
root grab in both cases. After resize, registration used the disjoint
heading to locate the decorated window's viewport. It never registered
against the canvas, translated the sample to find a better match, or
rescaled an image. Physical phones, OS scanout and zoomed-pixel identity
were outside this test. The first measured loss is the snapped canvas
presentation rectangle after a correct GPU draw and texture copy.

## Records and replay

The seven assets in served/ came from playground_vertex_color_example in
scaffolding/tools/package_playground_assets.tower. HTML and page.mjs
come directly from scaffolding/examples/shader_vertex_color/webgpu.
fragment.wgsl comes from shader_indirect/shaders/flat_fragment.wgsl
and presentation.mjs from shader_fragment/webgpu. The registered package
entry, served bytes, manifest and all seven successful HTTP response
digests agree. The link in playground/index.html targets the same directory.

Under each matrix-{before,after}-{emulated,native}-DPR-base directory,
initial is the untouched initial visual viewport, original and swapped
are scale-one selections and resized is the return to original after
resizing. The unqualified PNG is the whole emulated device surface.
Suffixes -compositor and -x11 are the whole raw compositor and desktop.
JSON holds CSS, viewport, device content extent, image filtering, backing
extent, launch flags, HTTP and WebGPU identity. The .rgba8unorm file is
the 16,384-byte map with original first, swapped second, row pitch 256.
pixel-validation-final.log contains strict offline results. The earlier
stock page drifted above scale one on resize; its fixed-size crop is
logged independently. The corrected page remained at scale one.

Host 12 used an EPYC 7282 and one RTX 3090 on Vulkan, driver 565.57.01,
device 10de:2204, non-fallback. Host 11's retained capture used an RTX
6000 and Chromium 156. Host 12 used headed Chromium 159.0.8154.6, Node
24.22.3, Playwright 1.65.1, TigerVNC/Openbox and one browser at a time
under /tmp/tower-host12-timing.lock. Both six-vertex draws bound the
recorded signed XY and unsigned color streams. Each saved texture copy,
submission, completion and map is in trace.json/final-trace.json. The
corrected package passed the documented --bound-vertex runner including
a regenerated incomplete swap control, unsigned layout refusal and live
mobile regression. The unmodified Harbor hardware test passed on the
updated shared presenter. See final-ordinary.log and shared.log.

For the original host layout, extract the archive at /tmp/tower-9097c83c
so this report is evidence/REPORT.md. Use a separate output directory
for a replay, preserving the sealed originals. Set up the evidence
harness's site/before/shader_vertex_color from b675248a.tar.gz and
site/after/shader_vertex_color from served/. Extract b675248a.tar.gz to
baseline/. In an isolated local clone with the named public parent,
verify and fetch source.bundle, then materialize that revision as main/.
Install or link the locked Playground dependencies under main/playground.
The harness scripts give exact commands, launch flags, library paths and
tool locations for host 12. Equivalent local tools need path adjustments.

```sh
flock /tmp/tower-host12-timing.lock evidence/harness/fixtures
flock /tmp/tower-host12-timing.lock evidence/harness/package
flock /tmp/tower-host12-timing.lock evidence/harness/display evidence/harness/matrix
evidence/harness/check-images
flock /tmp/tower-host12-timing.lock evidence/harness/display evidence/harness/timing
evidence/harness/summary
```

For the documented entry point copy the two verified WGSL files into
evidence/oracle/, serve package/ at /packaged/, and run the command in
harness/shared-checks. For Harbor also serve its library directory at
/harbor/ and first compile its display checker as in harness/shared.
The output of the standard wrapper build and the successful explicit-SDK
build of the same packager are recorded. The initial wrapper could not
find Scrt1.o. Direct driver attempts exposed entry-point/runtime link
requirements. The final recipe uses the public compiler in library mode,
the pin's hosted runtime without its executable entry, LLVM 19 and the
explicit GNU SDK. It completed packaging and file comparison twice.

## Timing

One warm-up pair followed by four measured alternating-order pairs used
the matched 2.625-density desktop. Both selected frames and both mapped
images passed on that device for every run. The 30 measured switches per
run exclude screenshots. Files timing/*.json retain the browser timings
and renderer counters, and timing/*.time retains GNU time results.

| Median, before / after | Measured values |
| --- | ---: |
| Navigation through map | 1021 / 956 ms |
| Button dispatch through queue completion | 18.0 / 17.7 ms |
| Button dispatch through next RAF | 32.05 / 31.90 ms |
| Harness wall and CPU time | 3.64 / 3.46 s wall, 2.47 / 2.49 s CPU |
| Maximum process RSS across samples | 240980 / 239156 KiB |

The latency includes event dispatch and refresh scheduling. Renderer
task time across 30 steps was 37/35 ms, with 30 layouts and 30 style
recalculations in both. Median heap deltas were 238824/238788 bytes.
These are short browser measurements, with warm files and a fresh
context/browser per run. There was no native code change or sanitizer
build of Chromium or its driver. Publication and hosted verification
remain with the rendering manager.
