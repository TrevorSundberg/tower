# Host 11 Draw camera comparison

**Pass.** The candidate, fresh public C control and both retained C controls produced identical full-viewport PNG files at all six controlled checkpoints. The decoded images contain 5,054,130 RGB pixels per run. Zero pixels changed. The frame numbers, input notices, GPU counts and all four logical memory spans also matched.

## Inputs and hardware

The public Draw deployment was 7be8d020b07454789195427588712c72ee465637. The worker rechecked the retained 325 files, their individual lengths and SHA-256 hashes, and the 477,698,462-byte total. The control measured 2,837 bytes with SHA-256 `88a9c78c0b3d56627759d0b42a4637f7dee870507c8b576990b561d5a9633307`. The private candidate measured 14,627 bytes with SHA-256 `797c735edc30cb34f2eff13ab8fe610be90e0195d480bf96abcb93a64dea2b2e`. The assignment identifies the latter as Draw 888c36f8, Tower a580e70a camera math and the C Wasm host. The worker tested the supplied compiled bytes. Draw's JavaScript renderer submitted the WebGPU commands.

The original 4fc8af3c replay archive (18,696,435 bytes) matched `a2c7e11659a6761997ae58fe8ebde685de252c65e8d69676b4efb6ab9ea63cc7`. The two required replay documents matched the assignment manifest. See input-checks.txt and the per-file freeze-check.log.

Host 11 ran Debian 12 x86-64, kernel 6.8.0-149-generic, on an Intel Xeon E5-2699 v4. The physical Quadro RTX 6000 UUID was GPU-26f60f6c-ead6-5faf-0253-a959b2e93a2d, PCI 00000000:89:00.0, driver 615.71.10. Headed Chromium 156.0.8078.108 used ANGLE/Vulkan on Xvnc/Openbox at 1440 × 900, DPR 1. Draw reported NVIDIA Turing device 0x1e78, fallback false, ordinary profile and multi-draw indirect. The original controls recorded the same physical GPU. Node was v24.22.3. Each browser started with its own empty profile and exited before the next launch. The site and SDK were retained locally. The checkout was at 62323bbe30d9674495563e7396a5f8bc22745151.

## Browser evidence

Both controlled arms issued the same 237 GETs for the same 236 distinct public files, counting the repeated URL. Their URL inventories also matched both prior C controls. All responses were HTTP 200. The DevTools observer retrieved and hashed all 237 browser response bodies in each new controlled arm. The 236 responses other than draw.wasm matched each other and the public manifest in length and SHA-256. There was one exact-URL fulfillment in the candidate arm. The browser's draw.wasm body matched its on-disk module in each arm. An independent digest of the bytes passed to WebAssembly.instantiate matched the corresponding response.

| Completed frame | Capture | Viewport | Changed pixels | GPU count words equal | Memory spans equal |
| --- | --- | --- | ---: | ---: | ---: |
| 1 | Trusted Play, initial camera | 1242 × 693 | 0 | 44/44 | 4/4 |
| 2 | D down | 1242 × 693 | 0 | 44/44 | 4/4 |
| 3 | D up | 1242 × 693 | 0 | 44/44 | 4/4 |
| 4 | Browser resize | 1042 × 603 | 0 | 44/44 | 4/4 |
| 5 | Trusted fullscreen click | 1440 × 844 | 0 | 44/44 | 4/4 |
| 6 | Native Escape and restore | 1042 × 603 | 0 | 44/44 | 4/4 |

The counts comprise 32 main, four water, four vegetation and four dispatch words per frame. Each checkpoint followed queue completion and mapped readback. The captured spans were camera (20 bytes), TAA (32), frame (128) and temporal (176). Across six frames, all 2,136 bytes matched. The independent ABI driver also matched four spans at each of 36 checkpoints, including 32 seeded move/look updates. The PNG hashes appear in check-controls.log. The decoded RGB hashes and pixel metrics appear in pixels-c-tower.json. The six captured JSON files per arm contain the actual input notices, all count words, pointers, span bytes and geometry.

## Real clock and timing

The controlled scene used tier 5, manual time, a fixed V8 seed and three clock reads per frame. The 63 FPS in the controlled HUD is synthetic. After the clock was released, C and Tower paused at completed frames 21 and 22 respectively. Their live continuation captures differed at 324,863 of 628,326 pixels. The earlier C/C live pair also differed, at 231,335 pixels. These captures have different simulation times and may have different HUD readings.

The full instrumented C run used 44.15 s wall, 54.17 s user CPU, 13.47 s system CPU and 327,460 KiB maximum process RSS. Tower used 50.99 s wall, 59.44 s user CPU, 14.28 s system CPU and 310,388 KiB maximum process RSS. Each is one end-to-end observation including browser startup, transfer-body hashing, screenshots and shutdown. Camera performance was not measured independently.

In the separate default-query run, the candidate reached Ready at 25.888 s and the first sample at frame 4 had 472,686,455 bytes uploaded. Following streamed play, D input, resize, fullscreen and Escape, the final sample had 537 completed frames, tier 5, 443,684,202 bytes loaded, 933,784,447 bytes uploaded, a populated mapped readback and zero Draw errors. All 237 response bodies verified. The URL inventory matched the retained default-query C run, which finished at 501 frames. The candidate's 112.20 s wall, 63.83 s user CPU, 15.78 s system CPU and 279,140 KiB maximum process RSS cover the whole instrumented session. Differences in live timing, FPS and final frame number are outside the controlled pixel comparison.

The result covers this compiled camera module, frozen island, browser, adapter and input sequence. JavaScript retained WebGPU submission throughout. The review left the Tower checkout untouched.
