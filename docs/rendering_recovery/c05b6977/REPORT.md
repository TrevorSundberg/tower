# Slot 4 native Wayland presentation

The published two-triangle Linux launcher passed. On one 640×400, scale-1 headless Sway output, all 22,528 visible RGB pixels across the three states matched the producer's Tower PPM files. A traced run and a second run without the requested Vulkan layers each passed independently. The test used the stock extracted open script with no arguments, invoked from the separate external directory recorded in launcher-cwd. The packaged SDL was mapped from the extraction. The checkout stayed at 69153bf8a1256b218c59382eb6ff0fa5b2f50c61.

## Inputs

The two receipt member maps were empty. Both receipt hashes and sizes verified, as did all 97 files indexed in 755d94ff and all 107 in 32d65ea0. A fresh HTTP 200 from GitHub raw content at c69e7aa84274517059c2f3ef67b27a6cf031be97 returned the 1,295,630-byte archive. SHA-256 was abf48bbb0f7b37f6490b92a5742206e5b49cb0d154dd2773ce8f493c2919ed72. The bytes matched the local Git blob and the producer's archive. The internal manifest matched the staged PAYLOAD.sha256 and verified all 18 files. The documented public /downloads/ URL returned HTTP 404. An initial probe using the repository subpath also returned 404.

The original and swapped RGB references matched the color channels of the separate 755d94ff RGBA files. All three PPMs matched the retained host 12 X11 NVIDIA, X11 software and Wayland software crops. Host 12's NVIDIA-only Wayland run reported VK_ERROR_OUT_OF_HOST_MEMORY at SDL Vulkan surface creation. Its observations are historical. The standing browser matrix was not invoked.

## Hardware observations

Both DRM nodes opened O_RDWR as UID 1001. Sway 1.10.1, wlroots 0.18.2, and libgbm1 25.0.7 package hashes matched 755d94ff. The compositor logged the RTX 3060 Laptop GLES2 renderer, EGL vendor NVIDIA and GBM backend nvidia on renderD129. With Xwayland disabled, DISPLAY unset, SDL_VIDEO_DRIVER=wayland and the NVIDIA ICD selected, SDL logged wayland, VK_KHR_wayland_surface and the discrete RTX 3060 Laptop GPU. The UUID was ede38fa85d359c56d65f1daa39181f4c, PCI 10de:2560, NVIDIA driver 615.71.09. Graphics and present both used family 0. The traced surface-support query for family 0 returned VK_SUCCESS and pSupported=1.

Both runs used format 37 (RGBA8 UNORM), FIFO, and three swapchain images. The full-output grim PNGs were cropped by adding Sway's window_rect offset to its container rect at each state. The coordinates came from IPC before capture, independently of the expected image. The same visible, focused xdg-shell window received C and the resize within each run.

| State | Crop origin | Extent | Compared RGB pixels | Different in each run |
| --- | --- | --- | ---: | ---: |
| Original | 80, 80 | 64×32 | 2,048 | 0 |
| C-swapped | 80, 80 | 64×32 | 2,048 | 0 |
| Resized while swapped | 16, 48 | 192×96 | 18,432 | 0 |

The first 64×32 chain returned two VK_SUCCESS presents and one VK_SUBOPTIMAL_KHR. A second 64×32 chain returned 65 successful presents. The 192×96 chain returned 30 successful presents. All 98 acquires and submits, 196 fence waits and three device-idle waits succeeded. The producer's per-frame draw/bind and image/queue consistency checks passed after accounting for the observed additional 64×32 chain and suboptimal present. Both applications exited 0 after Sway's close request. Both compositors exited 0 and the private runtime drained.

GFXReconstruct 0.9.18 omitted the unrecognized pNext structure type 1000361000 and warned about handle unwrapping. The Khronos layer warned once about its lack of support for VK_KHR_present_mode_fifo_latest_ready. The trace establishes the observed core calls and results. Trace replay fidelity for that extension remains unverified. The plain run independently confirmed the same selected device, chain extents and displayed pixels and had empty application stderr. Both compositor logs contain “Failed to get backend DRM FD” at startup/output configuration and window removal. Both also show successful NVIDIA GBM allocation on the render node. This was headless compositor RGB capture. Physical scanout and hardware timings were outside scope.

## Commands and files

Use the raw.githubusercontent URL in github-fetch.txt with curl -fLsS. Compare to git show c69e7aa84274517059c2f3ef67b27a6cf031be97:playground/examples/downloads/tower-vertex-color-19f80510-linux-x64.tar.gz, extract under “Desktop with spaces”, and run sha256sum -c SHA256SUMS inside tower-vertex-color. Extract 755d94ff as s4 and 32d65ea0 as s12 and verify each SHA256SUMS. Each launch used private userspace packages. tools-restore.sh records retrieval and extraction in book and modern using a private cache in /dev/shm named in the ram file. The crop tools came from bookworm netpbm and libnetpbm11 as recorded in netpbm-fetch.log, privately extracted into book. Keep runtime (mode 0700), external and evidence under the private parent. Each output directory passed to native-run.sh must be fresh.

    bash evidence/native-run.sh "$private_parent" native-1
    bash evidence/native-run.sh "$private_parent" native-plain plain
    # From evidence/native-1 with the book library path
    gfxrecon-convert window.gfxr
    jq -esf ../trace.jq window.jsonl

The archives, manifests and captured outputs were compared using sha256sum -c and cmp. The per-run observer.log records the complete launch, input, capture and crop commands. The packet includes full compositor PNGs, PPM crops, per-state geometry, CPU references, trace, decoded calls, raw process logs and exits. No repository files or publications changed.
