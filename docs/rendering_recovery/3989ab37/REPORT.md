# Native SDL3 two-triangle window across two Sway outputs

The published c69e7aa8 Linux package passed the same-window move, C color exchange, resize and return on slot 4. All 133,120 visible RGB pixels across the eight normal-policy captures matched the independent Tower reference at the active Vulkan rendering extent. All 92,160 pixels in four additional nearest-filter controls matched as well. The retained native qualification had observed three states on one scale-1 output. The earlier two-output WebGPU receipt checked a fixed 64×32 canvas. This run checked a native drawable that changed resolution with the output.

| State, original and C-swapped | Output and effective filter | Global logical client origin | SDL logical | SDL drawable / swapchain | Crop origin in whole-output PNG | Different / pixels across both colors |
| --- | --- | --- | --- | --- | --- | --- |
| Initial | HEADLESS-1, 1× nearest | 80,80 | 64×32 | 64×32 | 80,80 | 0 / 4,096 |
| Moved | HEADLESS-2, 1.5× linear | 1760,288 | 64×32 | 96×48 | 240,240 | 0 / 9,216 |
| Resized | HEADLESS-2, 1.5× linear | 1696,256 | 192×96 | 288×144 | 144,192 | 0 / 82,944 |
| Returned | HEADLESS-1, 1× nearest | 117,135 | 192×96 | 192×96 | 117,135 | 0 / 36,864 |

## Desktop and observations

The Ryzen 7 5800H host exposed 16 logical CPUs, with CPU quota 1536000 / 100000. The run used one compositor and one application at a time. Sway 1.10.1 with wlroots 0.18.2 logged EGL vendor NVIDIA, GLES2 renderer GeForce RTX 3060 Laptop and NVIDIA GBM on /dev/dri/renderD129. With Xwayland disabled and SDL_VIDEO_DRIVER=wayland, the app selected the discrete RTX 3060 Laptop via VK_KHR_wayland_surface, vendor/device 10de:2560, UUID ede38fa85d359c56d65f1daa39181f4c, NVIDIA driver 615.71.09. Both graphics and present used family 0.

Both outputs ran at 60 Hz with normal transform. HEADLESS-1 had a 1600×1000 physical mode and logical rectangle (0,0,1600,1000). HEADLESS-2 had a 2160×1440 mode and logical rectangle (1600,128,1440,960). The two mode definitions, layout and scale settings match the registered WebGPU desktop. Each capture recorded the active output and the same focused, visible xdg-shell container 7, app PID 3530756. The stock open launcher ran with no arguments from external/. Its process mapped the packaged SDL 3.2.24. The read-only Tower observer forwarded the app's SDL_GetWindowSizeInPixels call and sampled SDL_GetWindowSize, display scale, pixel density and display ID on that window. SDL identified HEADLESS-1 as display 2 and HEADLESS-2 as display 1. Scale and pixel density both read 1.0 / 1.5 / 1.5 / 1.0. The .sdl files record the IEEE 754 bits and the .boundary files give the post-capture log positions.

On wl_surface@3, wp_fractional_scale_v1@33 sent preferred_scale 120 → 180 → 120 in units of 1/120. wl_output advertised integer scales 1 and 2. The client created wp_viewport@32, unset its source rectangle, and set its destination first to 64×32 and then to 192×96. The trace shows no set_buffer_scale request for this surface. The dma-buf creations and Vulkan extents are in protocol.txt and qualification/window.jsonl. The crop origin was the global client origin minus the output origin, multiplied by output scale. All bounds landed on integral device pixels. Each crop had the same pixel dimensions as the drawable. The PNGs contain RGB; crop.py normalizes the decoded channels to RGBA with opaque alpha for comparison. The captures measure visible RGB.

For each fractional size and color, the same process stayed live while Sway changed only the secondary output's scale_filter from smart (effective linear) to nearest and restored smart. All four paired crops were byte-identical. At these aligned positions and drawable sizes the compositor showed one output pixel per rendered pixel. No sampler emulation or screenshot resampling was required. Swapchain memory was not independently read back. Physical scanout and other placements or scaling ratios remain untested.

## Vulkan completion

The trace recorded seven FIFO RGBA8 UNORM swapchains, with three images each. In creation order the extents were 96×48, 64×32, 64×32, 96×48, 288×144, 192×96, 192×96. The first two chains precede the settled initial capture. The chain history and the SDL display transition during startup are retained in window.log. Successful presents per chain were 1, 1, 51, 112, 111, 1 and 47. The sixth chain also returned one VK_SUBOPTIMAL_KHR present before replacement. All 325 acquires and submits, 650 fence waits and seven device-idle waits succeeded. The trace check paired each present with the acquired image index and each submit queue, and checked the two vertex bindings and six-vertex draws. The window and compositor exited 0.

GFXReconstruct 0.9.18 omitted an unrecognized pNext structure, type 1000361000. The validation layer reported limited support for VK_KHR_present_mode_fifo_latest_ready. Extension replay fidelity remains open. Sway logged unavailable DRM leasing on its headless backend and inability to raise scheduling priority. The first observer attempt, preserved in primary/, failed its observation check before capturing pixels because the SDL keyboard-focus getter yielded no sample. It drained before the successful run. The final observer reads the actual window argument to the app's geometry query. No browser, application rebuild or timing test ran.

## Inputs and reproduction

The review checkout was 19cd9732fac7b563448964ac48211ec694b38d13. The published archive is playground/examples/downloads/tower-vertex-color-19f80510-linux-x64.tar.gz at c69e7aa84274517059c2f3ef67b27a6cf031be97. SHA-256 abf48bbb0f7b37f6490b92a5742206e5b49cb0d154dd2773ce8f493c2919ed72 matched the prior package and all 18 payload entries passed. The executable and shader build source was 19f80510770a89a29225d3f628df68d80e24c863. The registered archives had empty required-member maps. Their sizes and hashes passed, followed by all 76 native and 97 WebGPU packet entries. input-manifest.json records archive digests and producer IDs.

reference.sh compiles only the published Tower fixture and its independent raster_oracle.tower at the measured extents, changing its two dimension constants. The fixture's original stdout always says 64x32. The script checks each file length. Both 64×32 RGBA files matched the retained WebGPU oracles. All nine original, swapped and resized native PPM files in the CPU, traced and plain sets matched their corresponding newly generated reference. The resized native reference was the swapped frame at 192×96. Input and output hashes are included.

1. Extract this packet, then run `sha256sum --quiet -c SHA256SUMS` in its root.
2. On the same host, enter a fresh empty directory and run the command below with absolute paths. It restores the private Debian userspace, checks package and tool hashes, starts the compositor, runs the exact launcher, decodes the full-output PNGs, regenerates the references and checks the Vulkan trace.

       bash /path/to/packet/reproduce.sh /path/to/Tower-at-19cd9732 /path/to/packet /path/to/c05b6977/evidence.tar.gz /path/to/755d94ff/evidence.tar.gz

3. For offline review, compare qualification/*.rgba with oracle/WxH/{original,swapped}.rgba using the dimensions in crops.txt. The corresponding complete PNG, output snapshot, window geometry, .sdl and .chain records are adjacent. pixels.txt lists each comparison. qualification/trace-summary.json, qualification/window.gfxr and qualification/window.jsonl preserve completion evidence.

The review made no tracked source or journal change. The rendering manager owns integration and publication.
