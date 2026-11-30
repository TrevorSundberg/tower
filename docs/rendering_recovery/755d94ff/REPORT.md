# Host 4 presented both two-triangle frames across a native Wayland output move

All eight button selections passed. For each selection the two 64×32 RGBA8 textures matched both independent Tower CPU files byte for byte. The selected frame matched all 2,048 pixels in each separately acquired Chromium and Sway screenshot, including opaque alpha. The surrounding one-device-pixel border was white. No first differing pixel occurred, so the conditional post-screenshot bitmap control was unnecessary.

## Observations

The browser process was 3471118, Sway container 7, app ID chromium-browser, shell xdg_shell. The document frame and loader IDs in primary/preflight.json recur in all eight per-selection records. Each acquisition checked the actual browser window and output. Real Sway IPC moved and resized the floating window. Chromium used native Ozone Wayland with Xwayland disabled. No DPR emulation ran.

| State (both selections) | Output and DPR | Window | CSS viewport | Browser crop x,y | Sway crop x,y |
| --- | --- | --- | --- | --- | --- |
| Initial | HEADLESS-1, 1 | 1060×820 | 1060×677 | 32,88 | 192,311 |
| Moved | HEADLESS-2, 1.5 | 1060×820 | 1060×677 | 48,132 | 185,437 |
| Resized | HEADLESS-2, 1.5 | 920×704 | 920×561 | 48,132 | 290,524 |
| Returned | HEADLESS-1, 1 | 920×704 | 920×561 | 32,88 | 262,369 |

The browser crop used the canvas layout rectangle and observed DPR. A unique heading patch registered the browser content origin inside each full grim capture. The independent Sway window geometry agreed to device rounding. primary/pixels.jsonl records the candidates, origins, dimensions and difference counts. primary/ contains eight raw texture pairs, eight uncropped CDP PNGs, eight uncropped output PNGs, per-selection JSON and startup/completion GPU records. The displayed image was captured after the selected queue completed and two animation frames. The full outputs measured 1600×1000 and 2160×1440.

## Capability and inputs

Host 4 d53cc2778f46 exposed card2 and renderD129 to ordinary O_RDWR by UID 1001. Driver 615.71.09, NVIDIA GeForce RTX 3060 Laptop GPU, PCI 0000:01:00.0. Sway 1.10.1 and wlroots 0.18.2 created a GLES2 renderer and NVIDIA GBM allocator on renderD129. Chromium 156.0.8078.108 (revision 730482a940ce25ae7cf051320d8340e793acf8b9) reported ANGLE_OPENGL on NVIDIA, GaneshGL and GPU compositing enabled. The sample's configured GPUCanvasContext device reported a discrete NVIDIA Ampere 0x2560, Vulkan, driver 615.71.09, isFallbackAdapter false. The launcher checked the compositor log at startup. The browser preflight recorded the application adapter and checked the compositor-facing browser configuration before the first cross-output move. The same device details were read after each selection.

The checkout stayed at 7e7264a788eeb10bdb4d22c51c4b987eb02676f5. Both supplied receipts had empty required-member maps. Archive size and SHA-256 matched input-manifest.json, and the per-receipt logs cover all 200 and 447 indexed files. The original and swapped CPU RGBA files came directly from 15107cec and have SHA-256 dbd33a51a2f6a24bea0dbbf5c6c1192dd4cb03f94a1a751d38bb8b8aa359272c and 7f2612ae3fee4edad654a581446daece2988e6a118bf4ee0f1e84016bbf05233 respectively.

The browser loaded https://tower-lang.org/shader_vertex_color/ directly. All seven HTTP 200 response digests in primary/delivery.json matched the served files from 15107cec and the individual source blobs at d380abcac87d270c1975b63c8be4a0f25e36b0b2. A separate GET of each public file also matched. git-blobs.txt lists source paths. The published Pages ref recorded in the retained receipt is eb9510dba4c48091d43c418afa6a8f1f9fbb5a24. A preliminary comparison to docs/evidence/shader_vertex_color/webgpu.zip at d380abca stopped at index.html byte 41 (cmp exit 1). That older archive was excluded from qualification. The accepted comparisons used the individual Git source blobs, retained served files, and new public responses.

On host 12, re-decoding the retained 15107cec hardware captures with its original decoder again gave 0 differing pixels in each texture and 2,048 differing pixels in every browser and compositor crop. Both separate post-screenshot bitmaps matched there. That run used Pixman. Host 4's c12f58fe established the same GPU compositor and browser path for an earlier sample. Its retained comparison table and system info are labeled c12-other-sample. The new observations qualify the public two-triangle sample on hardware-backed headless Wayland outputs. Physical monitor scanout and performance were outside this check.

## Commands and exits

The earlier private userspace tree had been removed. On the same worker we re-extracted signed-distribution userspace packages privately, using the exact retained hashes for Chromium, Sway, wlroots and the compositor libgbm. The host driver and device permissions were unchanged. The package lists, checksums, restoration scripts, executable digests and actual launch trace are included. book-restore.sh expects the supplied c12 evidence extracted under prior/ beside book/ and debs/. modern-tools.sh takes that parent directory as its argument. env.sh names the existing Playwright modules. One compositor and one browser ran. host.txt records CPU model, logical CPUs and quota.

From the evidence directory underneath that private parent, with runtime/ private to the worker, the acquisition and validation were:

    timeout -k 5 105 bash run.sh primary
    python3 decode.py primary > primary/pixels.jsonl

Both commands exited 0. For replay, pass a fresh output directory name to both commands. The exact socket, GPU flag set, output modes, IPC and capture calls are recorded in run.sh, browser.cjs, sway.conf and primary/launch.log. An expired DevTools URL identifier was removed from the Chromium log. The process cleanup waited for the private browser and compositor, the private runtime directory was empty, and gpu-after.txt records the final GPU state. The evidence packet is for the rendering manager's review. There was no repository edit or publication.
