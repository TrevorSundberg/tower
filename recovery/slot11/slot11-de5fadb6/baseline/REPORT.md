# Host 11 Draw island comparison

Assignment 4fc8af3c-7207-4110-a138-7774e7291366. The public C baseline passed on the Quadro RTX 6000. The compiled-camera comparison requires the assigned 14,627-byte member. Its expected SHA-256 is 797c735edc30cb34f2eff13ab8fe610be90e0195d480bf96abcb93a64dea2b2e.

## C baseline

Draw revision 7be8d020b07454789195427588712c72ee465637, 325 frozen public files, 477,698,462 bytes. Both identity records and per-file verification results are included. The browser launched on a 1440 × 900 Xvnc/Openbox display with the same headed Chromium 156.0.8078.108 and ANGLE/Vulkan hardware flags as the previous public-site run. Draw selected NVIDIA Turing, Quadro RTX 6000, 0x1e78, fallback false, ordinary multi-draw indirect. The NVIDIA ICD reported driver 615.71.10. The browser got and instantiated the normal C module, 2,837 bytes, SHA-256 88a9c78c0b3d56627759d0b42a4637f7dee870507c8b576990b561d5a9633307. There were 237 HTTP 200 responses for 236 distinct manifest files.

The controlled run completed six numbered frames and their mapped indirect-count readbacks. Trusted Play started the scene and the D key moved X from -21.23486328125 to -17.39486312866211. Key-up held position. The render extent changed from 1242 × 693 to 1042 × 603, then to 1440 × 844 on a trusted click of the page's fullscreen control. A native Escape restored 1042 × 603. The recording contains full-frame screenshots of all six stages with HUD and controls. Streaming had already uploaded all 933,784,447 bytes through tier 5. The real-clock continuation reached 22 completed frames and had no reported errors.

The first attempt completed four controlled frames, then timed out waiting for exactly 900 CSS pixels of height. Chromium's no-sandbox infobar occupied 56 pixels in fullscreen. The corrected assertion checks fullscreenElement, trusted action, display width, expanded height, and Escape restoration. Across the four overlapping captures the independent C launches agreed in every RGB pixel, all four memory spans and every mapped count. See pixels-c1-c-fixed.json. c1 is an incomplete run.

The completed C validation took 45.89 s wall, 19.61 s user + system CPU and 223,388 KiB max-process RSS including setup and capture. Simulated timing used for controlled screenshots is recorded separately in METHOD.md. No renderer speed conclusion follows from this measurement.

## Attribution and evidence

Draw's C ABI exports web_update, web_reset and four pointer getters. The renderer seeds 20 camera bytes and 32 TAA bytes, then writes the 128-byte frame and 176-byte temporal spans to WebGPU buffers. In the assigned candidate Tower provides the camera math, C retains host/state and Draw's renderer.mjs builds submissions, calls GPUQueue.submit and awaits onSubmittedWorkDone. Draw's streaming.mjs manages residency and nuclear.mjs prepares effect work. boot.mjs owns Play. The current experiment does not move submission or shaders to Tower. The prior Harbor demonstration is independent of this scene.

The full capture outputs are under raw/. METHOD.md records input order, host clock and pixel boundaries. REPLAY.md describes the commands and browser environment. Public manifests, GPU info, actual response hashes and error logs are included. No binaries or private source are in this packet. The Tower checkout remained at 62323bbe30d9674495563e7396a5f8bc22745151 with its existing local commit.

## Ordinary live streaming

A separate run at the public default query, using the frozen origin and a live browser clock, reached Ready at 26.108 s. At the first sample it had four completed frames and 472,686,455 uploaded bytes. After all five detail tiers, D, resize, trusted fullscreen and native Escape, the final paused sample had 501 completed frames, all 443,684,202 compressed bytes loaded, 933,784,447 bytes uploaded and zero Draw errors. The final GPU counts were mapped by draw.snapshot. Fresh screenshots and events are under raw/live-c2. The 105.50 s wall and 237,604 KiB max-process RSS cover the entire validation. An earlier live attempt (raw/live-c) lost its X connection during streaming when the separate host process exited; the client exited 13. host-arm.sh subsequently owned the X server for its entire run.

A second complete C run (raw/c-repeat) reproduced all six controlled frames.
Exactly 0 of 5,054,130 viewport pixels differed, including all HUD/control
pixels. All 24 logical memory spans and all six GPU count readbacks matched.
With the real clock restored, 231,335 of 628,326 pixels differed between the
two C live screenshots. Their counters/times were unconstrained.
