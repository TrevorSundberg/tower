# Host 4 compute-to-indirect acceptance

**Passed on the flagged hardware browser.** Headed Chromium 156.0.8078.108
on an X11 virtual desktop selected the NVIDIA GeForce RTX 3060 Laptop GPU
(0x2560, Ampere, discrete, fallback false), Dawn Vulkan, NVIDIA driver
615.71.09. The standalone ZIP supplied the served assets. A fresh Chromium
process on the same secure loopback origin with no GPU flags and no ICD
override exposed navigator.gpu but returned no adapter, zero modules and
zero submissions, exit 1. Its CDP feature status has WebGPU disabled.

| Input or result | Identity |
| --- | --- |
| Requested Tower base | 8dc7929c369b08ee64365da95f6e90e29da3d3eb |
| Local implementation | 0015064db3f9b3bb421362d417126d2ef4ff6db4 |
| Local review head | 35bc1162d082bba2a3a40d9c2a53bfc5d16ae1fb |
| Sibling rendering compiler review / implementation | 7852defc1f425e8879a0d4549e9eda081fe7be2c / ff00d042dfb3a68de124e4fa89c0275183725d17 |
| Raster review / implementation | 48c5485b63c36812f9cdad4bc99e5a3289a6d7c5 / ee475c759dcd2d177eff1f9b5c4d6c21201b2768 |
| Compiler packet 53957b55 | 3,561,169 bytes, SHA-256 4d087534576ccaf4175b5d89c95c139c3b0c3d8e822309e4cfb186170ca5f7fb |
| Raster packet 11d4c2fc | 3,889,237 bytes, SHA-256 4de2914ef0019b7d045dd02c05743c3b0f2695fbe8ba792c7acd85d0f80b4a08 |
| Standalone ZIP | SHA-256 d5d588cfb2447ac8cd5768e3e1d51c0087c0e659252adb293c71a329f56db3cb |

Both receipts, all 396/363 listed files and the final driver/resource manifest
verified. The input manifest declares no individual required-member selectors.
A supplemental check initially used the producer's earlier clean-driver.sha256
on the compute driver. It identified ten differences. final-driver.sha256
is the identity of the supplied executable and its adjacent resources and
passed in full. Both original packets and the three verified Git bundles
(worker topic, compiler history inside its packet, legacy fixture) are
provided for independent inspection. The explicit base and sibling compiler
input keep the application review focused. The worker made two local commits.
The journal-only public update 56aef33715973a0c058d4f8e71d382bd9721640b
merged cleanly in a merge-tree check. Remote publication belongs to the manager.

## Evidence from the same live device

The packet starts with 256 a5 bytes, four little-endian u32 draw arguments
and 12 bytes of 5a. Only vertexCount changes. The remaining words stayed
1,0,0 for all frames. A four-byte GPU seed copy precedes compute. The
recorder saw compute write access limited to one word at offset 256 and
drawIndirect bound to the same GPUBuffer at 256. For each accepted frame
there was one compute dispatch, one indirect draw, two copies to staging,
one queue submission of one command buffer, one completed queue wait and
one full read map. The only host writes were the three startup uploads.
Check raw/hardware/initial.json and the eight .events.json files.
These observations describe the browser API. The independently checked
map and compositor outputs establish the device and presentation results.

| Extent | Mapped bytes | Order | Native / GPU / compositor active RGBA SHA-256 |
| --- | ---: | --- | --- |
| 720×450 | 1,382,912 | 0,3,3,0 | clear 4bf63ef350dca49e566ec0df59539993eab340f0b982f5ae45eaf01f1507286f; triangle 2006e2dde3b82170c733d17bd4f8e72dbe634cebc7e175b675a070b706b9dfb3 |
| 511×293 | 600,576 | 0,3,3,0 | clear 367aa0315d5993ac29033d449d65205d5415cd76a95e3e04967ea8e451256c3c; triangle 10f32952aee8505a54736771f6de77afab97875082b199c633509878f9b99e01 |

The map begins at offset zero. The draw packet fills bytes [0,284), the
rgba8unorm copy starts at byte 512, and its row pitches are 3072 and 2048.
All packet and active pixel bytes matched the independent native Tower
fixture. The full maps include transfer padding. All readbacks were copied
before unmap. The recorder observed the same pipelines, groups and draw
buffer after resizing. Unconfigure and resource destruction followed drain.
The full-page and X11 desktop captures accompany the canvas PNGs.
Both 720×450 canvas regions in the 1200×850 X root at x=38,y=248 matched
the same native reference byte for byte. NVIDIA reported display inactive.
This qualifies virtual desktop composition. Physical scanout remains unmeasured.

The app submitted one startup frame before the deliberate bad encoder.
At encoder finish the real GPUValidationError said
`[Buffer "storage only"] usage (BufferUsage::Storage) doesn't include BufferUsage::Indirect.`
The complete message includes DrawIndirect at 256 and is retained in
raw/hardware/refusal.json. No submission occurred within this refusal. The
invalid buffer was destroyed. Eight independently validated frames and
32 paired timing frames then submitted successfully. Device and all owned
buffers were retired. The harness records the exact WGSL strings at module
creation. Their SHA-256 digests and raw bytes match the offline Naga outputs.

## Controls and remaining scope

Only local rendering example, qualification and journal files changed.
Both prior examples and their regression fixtures were replayed. The original
raster recorder rejects this GPU by an explicit Quadro model assertion. A
private copy using the observed laptop model completed both raster sizes,
colors, compositor comparisons, fullscreen transitions and other checks.
The old compute replay matched the archived 304 bytes. The legacy row-copy
and oracle matched the 3dd5f11f Git blobs from a direct child of Tower
a580e70a. Fresh CPU marker, guard and three short-input checks passed.
The retained 2×2 Vulkan evidence, including its adapter, is historical.
Draw C oracle identity 36f61b4b312e41846742985bab4884f99f2c62ed comes
from the supplied rendering contract. No Draw checkout was needed.

Both compiler widths reproduced all three stages and five Tower data files.
The predecessor compute CLI regression, vertex modules, fragment signature
and control-flow rejection cases passed at the documented scopes in
raw/regress.log. Address- and leak-instrumented native fixture checks passed.
The sanitizer helper needed a hosted runtime retaining its own print,
reallocation and deallocation dependencies. The logs preserve both failed
link attempts and the successful instrumented run. Source UBSan, a browser
race/GPU sanitizer, device loss, other GPUs and native Vulkan indirect
execution are outside the evidence. The new native oracle is serial.

Hardware timing began after pixel qualification. Direct and indirect counts
were paired on the same warm device, with identical seed copy, compute pass,
transfer, queue wait, map, host copy, guard check and retirement. Only the
draw API call changed in the control. Both paths checked all active pixels
outside the interval against the native oracle. Each count/size has one
warm pair and three timed pairs, with balanced ordering across the run.
See raw/hardware/paired.json, raw/perf-summary.tsv and raw/hardware.time.
The single browser client ran serial frames, on a Ryzen 7 5800H, 8 cores,
16 logical processors, quota 15.36 CPUs. Whole-harness wall/user/system
time was 3.86/1.74/0.85 s and maximum RSS was 262,148 KiB. Measured
direct/indirect medians in ms were 5.5/6.3 (small, clear), 5.3/5.2
(small, triangle), 8.2/8.2 (large, clear) and 7.9/7.8 (large, triangle).
These end-to-end samples include host readback; no GPU-only or speedup
claim follows. The failed preliminary timing-control reference and the
resolved fractional canvas capture are documented in the project journal.
