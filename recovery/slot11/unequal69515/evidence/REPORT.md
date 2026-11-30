### Opening the checked unequal-w triangle from the Playground

Rendering assignment `69515bd6-4448-4bd8-9265-ae4dcab77f2a`, host 11.
The Project pane links to `./shader_perspective/`. Original and Edited select
the two saved images on one canvas. The existing graphics projects remain
in the editor's project picker. The collector also emits the seven flat
sample files at the published `./shader_vertex_color/` URL.

**Inputs and reconciliation.** The supplied 7,132,194-byte archive from
`53ba9431` has SHA-256
`c96f7f3c75d71e286a15bf84bfac2ba1c66bec4cf27064854f5c05ca337d57b8`.
All 363 indexed regular files passed, and the inventory accounts for every
regular member besides its own manifest. All 72 installed compiler files
matched. The Pages compiler download matched
`138bdc4ebdb74e1240ca2a1c8fa1a6c1cb0882bb0a1f278f37426f0bd6adb895`.
The shared worker checkout had 19 local commits. Its opening pull encountered
old shader conflicts. Aborting restored that checkout. The source bundle
was produced in a separate local checkout on main.

Implementation `55ef8ad752ea805ba4aac89cef982a6f48fb5450` includes the
new editor from `19cd9732`, the complete-stdin fixes through `caa701d0`
and desktop downloads from `4bc80f06`. The first assembly on `e4e7bcb7`
had a flat sample link. The new editor replaced its standalone launchers
with editable projects and removed the direct flat URL. The merged collector
retains the editor's catalog and restores the requested flat URL. Its test
now checks the two directories and pins the four shader/stream hashes.
Final assembly used Pages `84f650fa30d0db689c4c0bf69a4c7d5bceddb667`.
Of its previously indexed assets only the Playground index changed.
The collector added both seven-file samples and indexed the pre-existing
build marker. Unchanged reactors, compiler project, downloads and marker
come from Pages. The packet carries the previous manifest with its receipts
and the new collector inventory separately for the publisher.

**Shader and stream identity.** The producer's `e21eb196` driver recompiled
`smooth_vertex.tower` entry `perspective` and `smooth_fragment.tower`
entry `pixel` with one job and `--target webgpu-spirv`. These sources and
the Tower stream fixture match `e21eb196`. Both binaries passed
`spirv-val --target-env vulkan1.1` and matched the producer's four-worker
outputs. Its pinned naga-wasi-cli 0.1.0 reproduced both WGSL files. The
rebuilt `webgpu/fixture.tower` reproduced the signed vertex pairs and the
four IEEE-754 words including the edit. All seven collected perspective
files matched the corresponding producer members, including shared
`page.mjs` and `presentation.mjs`.

| Checked input | Bytes | SHA-256 |
| --- | ---: | --- |
| Vertex SPIR-V | 880 | `fc6e7255aec78c1d23dd93e13ae3cacd6e9cb5eac28a314650df3fee690f8ad7` |
| Fragment SPIR-V | 348 | `42b2c8e137924f509b020c2133fcd9133a2542c00d205c6ad6179aee269f4094` |
| Bound vertex WGSL | 887 | `bb1498c8ee8c8c8830f8db700a30a456328074b53ab57a1f1b4fb1287d93706e` |
| Bound fragment WGSL | 307 | `8d0b8d8464be94e4197a6179ae73330c6d5900fd808b3b52effa9805b271363c` |
| Position upload | 12 | `8844b781327e7e8e50af8b4ced2ff4b11e398e55a4fad14189e251d0b7d7c7c5` |
| Value upload with edit | 16 | `c215755794210e90d92868eb5012e9d07820ff8605477a9de6e9744d7ba3cbe9` |

**Visible output.** Headed Chromium 156.0.8078.108 selected the discrete
NVIDIA Quadro RTX 6000 (10de:1e78, Turing), Vulkan driver 615.71.10,
fallback false. ANGLE Vulkan and GaneshVulkan composed the scene. The
test followed the actual link, observed the two upload buffers immediately
before unmap, and compared both shader sources on the pipeline bound at
both draws. The trace records a single submission, queue completion and a
16,384-byte mapping of two rgba8unorm images, pitch 256. At DPR 1 the
64×32 canvas began at (32,88) on the 1440×844 browser surface and (32,144)
on the 1440×900 TigerVNC/Openbox desktop. Full PNGs and lossless crops
are in the packet. The two crops from each surface matched the mapped pair
and the retained native pair, SHA-256
`976b5fecd78ba058b23f521fdda8d7753d147911da14e811bad1775a5b452454`.

| Pixel | Original perspective / affine / observed red | Edited perspective / affine / observed red |
| --- | --- | --- |
| (13,6) | 29 / 52 / 29 | 39 / 74 / 39 |
| (17,7) | 60 / 87 / 60 | 81 / 125 / 81 |
| (10,11) | 34 / 44 / 34 | 38 / 54 / 38 |
| (13,13) | 58 / 74 / 58 | 68 / 96 / 68 |

The integer replay checked every clear pixel and every covered GBA channel.
Of 160 covered reds per frame, 154 Original and 156 Edited matched rounded
perspective exactly. The other ten were one code low. Zero matched affine.
The same desktop GPU rendered the emulated 393×851 CSS viewport at DPR
2.625 and 1.375, visual viewport scale 1. Both whole browser surfaces
yielded 64×32 physical crops identical to the mapped frames. Physical
phone hardware and physical panel scanout remain untested.

The packaged flat URL passed its two frames, incomplete-swap and unsigned
format controls on desktop, and both frames at both mobile scales. The
live flat URL also passed on the Quadro. HTTPS served the earlier flat
page script (55b1ffb0) and build marker `6cb0f6b1`. The perspective URL
returned 404 before publication. Atomic publication, hosted perspective
verification and Jenkins status belong to the rendering manager.

**Checks and measurement.** On Debian x86-64, two Xeon E5-2699 v4 sockets
(44 cores, 88 threads), LLVM 19.1.7, the checked-in bootstrap built the
serial collector via `bash playground/scripts/build-bootstrap.sh --tools
package_playground_assets`. Initial CMake checks lacked SDK startup objects.
A clean CMake cache with the extracted SDK and a process-local mapping for
Scrt1.o, crti.o and crtn.o let the standard build run. The first desktop
capture found the SDK's Python lacked Pillow. Selecting the host Python
enabled X11 capture. A navigation assertion initially sampled the old URL
after a click. It now waits for navigation to the expected URL.

On CPU 8, one warmup and three alternating old/new samples used the same
release input tree and examples. For 50 examples-only collections the
median wall time rose from 0.20 to 0.30 s, CPU from 0.19 to 0.30 s,
maximum RSS from 2,828 to 2,840 KiB. The new collector writes and hashes
14 more files. For one full site collection median wall time was 1.85 /
1.76 s, CPU 1.85 / 1.75 s and maximum RSS 44,636 / 44,692 KiB. Timing used
the complete-stdin Pages freeze before the additional desktop downloads.
No parallel packager or GPU throughput measurement was made. Allocation
counts and GPU timestamps were unmeasured.

The ordinary packaging test passed its manifest, catalog and failure controls.
The LLVM address-instrumented Tower collector and leak checker reproduced
the ordinary output. Removing the perspective color stream returned exit 1,
named the missing file, and left the fresh output without a manifest.
Restoring it reproduced the ordinary output. This serial collector has no
worker transport. Source-level UBSan, Chromium and GPU driver sanitization
were outside this run. The established deployment verifier matched all 188 served assets, ran the
desktop and mobile editor checks, and exited zero. Both existing game-download
browser tests passed on the same assembly. GPU commands,
measurements and raw captures are in the worker packet.
[Reproduction instructions](../scaffolding/examples/shader_vertex_color/webgpu/README.md#check-the-packaged-playground)
