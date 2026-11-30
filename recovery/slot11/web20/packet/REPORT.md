# Three-region canvas on host 11

**Passed.** The original and edited canvas matched every RGB triplet in both
the independent coordinate prediction and the retained Tower CPU images after
a live resize to 511×293. The same comparisons passed at 720×450. A fresh
extraction of the final ZIP reproduced the result, trusted fullscreen,
native Escape restoration and a real fullscreen Permissions Policy refusal.

| Input at fe36feb7 | SPIR-V SHA-256 | Browser createShaderModule WGSL SHA-256 |
| --- | --- | --- |
| Vertex | 3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7 | a50fe12d14bbf49920b269ce52d524353aeb3533715191654ed5e1670cedb902 |
| Original fragment | bd6ae9e15a9023ba0b3c450c1bf8cc8b9a74b0b619a426f152d81215dd3fa58c | 71327006d72630530f17e45c59430017659b193c42fd030b4f37b2424a60fd04 |
| Edited fragment | 335b6b27084623e4f29677199eec84962adbc941c4bd17139fa4ded349380273 | 8556cccf852e44d06c585450961200a0ff0270d5f58e0da0b3661b5da7092399 |

The original Tower source matched color_regions.tower in fe36feb7 and the
vertex source matched triangle.tower in the verified window kit. The vertex
module from the captured pipeline matched checks/vertex.1.spv. The public
presenter matched presentation.mjs in the sealed served.zip. Both input
receipts and all 18 required members passed hash and length checks. The
additional 720×450 CPU references matched the first receipt's SHA256SUMS.
site.sha256 identifies the ordinary sources, SPIR-V, generated WGSL and
browser entry points individually.

Naga WASI CLI 0.1.0 converted the literal modules offline with default
options. The npm tarball SHA-256 is ecbdc446ba96dea8a26b8d89abb2969e3aa6f671f47386734f492e28a1ad1a5c,
and the enclosed converter Wasm hashes to 8728b3a7c3b94f3860fd03f5722b3bba3857379e6dce4eed181592e0b9c7996a.
The generated vertex entry adapts vertex_index to the signed input and
flips clip Y. The two fragment modules read WebGPU framebuffer position
without an additional flip, retain both conditionals, and use unpack4x8unorm
for Tower's packed low-byte-red value. No SPIR-V canonicalizer, postprocessing,
alternate formula or handwritten shader was used. All three outputs exactly
matched the UTF-8 strings observed at the actual browser API call. Naga
emits a trailing space on each stage attribute. The three git diff --check
diagnostics are retained in raw/whitespace.log to preserve exact output bytes.

Chromium 156.0.8078.108 selected discrete NVIDIA Quadro RTX 6000, Turing,
device 0x1e78, non-fallback, Vulkan, driver 615.71.10, PCI 00000000:89:00.0.
The page drew a three-vertex triangle to the presenter's current surface in
rgba8unorm. At every checkpoint the checker waited for queue.onSubmittedWorkDone
on the actual issuing device and two animation frames. It decoded the entire
native-resolution compositor PNG, cropped the exact integer canvas rectangle
and serialized row-major, top-first RGB8. The presenter, compiled modules and
WebGPU pipelines stayed live across the resize. raw/fresh/gpu.json and
raw/fresh.jsonl retain browser identity, queue evidence and per-image hashes.

| Canvas | Blue, x < y (20,100,180) | Ivory, x = y (255,255,224) | Orange → green, x > y |
| --- | ---: | ---: | ---: |
| 720×450 | 101,025 | 450 | 222,525 |
| 511×293 | 42,778 | 293 | 106,652 |
| 1440×844 fullscreen viewport | 355,746 | 844 | 858,770 |

The Tower checker predicts each row from its prefix length, diagonal and
suffix using independent literal RGB triples. It checks origin, orientation
and channel order across the full image and requires original (225,84,40)
to become (24,170,90) at every suffix pixel. Both CPU comparisons at 511×293
covered all 449,169 bytes. Their SHA-256 values are c294525742edc3f3f109eb19c9e365bae8684018feac3bd529fec25375fc00e2
and d988381a0d5306913a57cd49d28ac2318f007a55a0cf2d39a8689228e9f59c6f.
The retained CPU images cover both selectable sizes. Fullscreen used the
coordinate checker alone. X11 native Return produced trusted user activation
and _NET_WM_STATE_FULLSCREEN on a 1440×900 window. Escape restored the
1100×850 window at (10,10) and the byte-exact 511×293 canvas. A separate
trusted click in a fullscreen-denied frame reported TypeError: Disallowed by
permissions policy, fullscreenEnabled false, no fullscreen element.

The source commit is 50df1d1d30376b19d6cff7bd3934a3f695a76431, a focused child
of fe36feb7f0eb0f36a1d597779a3add3a68449322 on isolated main. review.bundle
restores the complete series from a580e70af42e67d5309c4121737fa9e21652a9dd.
A separate restore passed bundle verification, fsck and a complete directory
comparison against the extracted site. The ZIP hashes to e60679401c9bf587f403c98b2e116860aef31aef0107161c3d1dfd192dd4824c.
Publication belongs to the rendering manager. Implementation and test have no
Draw or push-constant dependency. The older guarded 2×2 fixture files are
absent at the rendering base. The copies retained by 146ab8dc matched both
authorized Git blobs at 3dd5f11f and their SHA-256 manifest. Their 12-byte
pitch, guard, short-pitch/span and Vulkan transcript are historical evidence
in inputs/legacy. This run exercises the three-region sample.

Two successful full checks used one fresh-profile browser at a time, on dual
Xeon E5-2699 v4 (88 logical CPUs, 10.56 CPU quota), warm shared OS caches of
uncontrolled residency. The hardware run used 5.02 s wall, 3.76 s user, 1.29 s
system and 229016 KiB max RSS. The independent final ZIP replay took 4.95 s
wall, 3.72 s user, 1.21 s system, 222824 KiB max RSS. These measure the whole
validation process. There is no earlier WebGPU implementation of the sample
in the reviewed tree for a before/after speed comparison. Physical scanout,
alpha, browser/driver sanitizer coverage, GPU timestamps, driver allocations
and other adapters/backends remain unverified. The browser emitted host
D-Bus/settings diagnostics, retained in its stderr. The checked frames
recorded empty error lists.

The first runner timed out expecting fullscreen content height 900. The
window manager had entered fullscreen and Chromium exposed 844 content
pixels. The second runner passed all pixels and Escape, then encountered a
missing test observer in a newly created iframe after reconnect. The fixed
runner installs the observer in the child before its trusted click. The two
failed runs and time statuses are retained. Initial checker linking failed
against a development SDK without libc.so.6, then succeeded with the composed
sysroot in REPLAY.md. The original setup shell lacked jq and the python
alias. The completed manifest check used python3. All final checks used the
uncut logs and the normal loopback page. Raw data and replay commands are
in this packet.
