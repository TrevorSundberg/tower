# Native Wayland verification of the public two-triangle sample

Assignment 9cf931e2-810b-41b4-886c-608adbebce0f ran on shared-pool host 2 on 2026-11-30 UTC. **Blocked at compositor startup.** Sway could not open the only DRM render node. The two-output visual acceptance check remains unverified.

## Acceptance

One native Ozone window on a GPU-backed Wayland compositor must load the seven registered public responses and select both Original and Swapped at initial 1×, moved 1.5×, resized 1.5× and returned 1×. Require both mapped textures and the selected 64×32 frame in independent browser and compositor screenshots to match the Tower CPU RGBA bytes. Locate the crop from the heading or desktop geometry. Require hardware WebGPU, hardware browser composition and a usable compositor allocator before moving. The observed failure occurred before any window existed.

## Current host

The NVIDIA driver enumerated a GeForce RTX 3060 desktop, device 10de:2504 at 0000:07:00.0, driver 615.71.09. Both DRM nodes resolve to that PCI device. The worker ran as uid/gid 1001 with sole group 1001. The render node is 0660 root:109 and the card is 0660 root:44. The NVIDIA GBM backend is installed. Both read/write open probes failed with EACCES.

Using the same Sway 1.10.1 / wlroots 0.18.2 versions and dual-output configuration as the registered trial, we selected GLES2 and the enumerated render node. Sway's own openat of /dev/dri/renderD128 with O_RDWR|O_CLOEXEC failed with EACCES. Sway reported no DRM FD available and exited 1 before EGL renderer or GBM allocator creation. Its runtime directory was empty after exit. See current/sway.log, sway-device.strace, sway.exit, host.log and shutdown.log. The hardware listing identifies the installed device. Application adapter selection and browser hardware composition require a running compositor.

There were zero current browser launches, moves, texture mappings, captures or canvas bitmap reads. No private compositor, browser or workers remained running. A usable DRM render node for the assigned worker identity, or access to an already-qualified GPU-backed compositor in the existing pool, is the prerequisite for the remaining checks. The failure provides no evidence for a sample edit. This was a read-only verification at checkout 8bf7c13f17701e6813b721b5cf255fa24e87ac6e. No commit, publication, CI run, host permission change or allocation change was made.

## Public delivery and retained comparisons

Seven direct public GETs returned 200 and matched both the individual Git blobs at d380abcac87d270c1975b63c8be4a0f25e36b0b2 and the seven retained browser response digests. public/ contains each body, status, headers and exact source path, Git object and SHA-256. These GETs establish current delivery. The browser observation in comparison/delivery.json belongs to host 12.

Both input receipts matched their declared sizes and SHA-256. Both required-member maps are empty. All 200 indexed files in 15107cec and 447 in c12f58fe verified. The earlier 15107cec primary run used the same two triangles, an RTX 3090 Vulkan device and Pixman. Offline decoding of its retained PNGs reproduced its per-frame JSON byte for byte. All eight saved 16,384-byte texture-pair readbacks equaled the registered CPU originals concatenated in frame order. For each selection all 2,048 pixels differed in each of the heading-registered client and compositor crops. Rechecking the bounded control's two post-screenshot 1× bitmaps gave exact matches to both CPU frames. The nonzero visible comparison exit is preserved. No software matrix was rerun.

For c12f58fe, the retained log shows the RTX 3060 Laptop, NVIDIA GLES2 and successful NVIDIA GBM allocator creation. Its native Chromium used ANGLE OpenGL/GaneshGL with Vulkan WebGPU. The 20 nominal browser and compositor crop records across its five checkpoints all have zero differing pixels. Its source was the different sample at 48c5485b63c36812f9cdad4bc99e5a3289a6d7c5. Those results establish a positive configuration for that sample only. This assignment measured no performance.

## Replay of the observed gate

Use an extracted 15107cec packet for the original two-output sway.conf and modern-tools.sh. The current host downloaded trixie packages to a private cache and extracted them with dpkg-deb. current/downloads.sha256 identifies the exact packages. The retained helper obtains the equivalent private sysroot under modern/sys. With W set to the private parent directory and P set to this packet root, run as the worker identity. Use a private empty runtime directory and the DRM node belonging to the worker's GPU.

```bash
lib="$W/modern/sys/usr/lib/x86_64-linux-gnu"
mkdir -m700 "$W/runtime"
env -u DISPLAY -u WAYLAND_DISPLAY -u SWAYSOCK \
  XDG_RUNTIME_DIR="$W/runtime" XDG_DATA_DIRS="$W/modern/sys/usr/share:/usr/local/share:/usr/share" \
  WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=2 WLR_LIBINPUT_NO_DEVICES=1 \
  WLR_RENDERER=gles2 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD128 \
  timeout -k 2s 12s strace -f -qq -e trace=openat -P /dev/dri/renderD128 -P /dev/dri/card0 \
  -o "$W/sway-device.strace" "$lib/ld-linux-x86-64.so.2" --library-path "$lib" \
  "$W/modern/sys/usr/bin/sway" --unsupported-gpu -d -c "$P/current/sway.conf"
```

For each entry of public/verified.txt, fetch the named asset under https://tower-lang.org/shader_vertex_color/ (use the directory URL for index.html). Compare the downloaded bytes with git cat-file blob d380abca:SOURCE_PATH and with the retained served/ file. From the extracted 15107cec packet the two archived-image commands were as follows.

```bash
/usr/bin/python3 decode.py pixman-vk-shared
/usr/bin/python3 verify-bitmap.py hardware-bitmap
```

The decoder returns 1 for the observed visible failures. The second command returns 0. CPU SHA-256 values and texture-pair hashes are in comparison/host12-storage.sha256. To verify this packet after extraction, run sha256sum --strict -c SHA256SUMS in its root.
