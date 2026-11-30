# Linux vertex-color download on native Wayland

Worker d0076a9d-730c-4457-8f1b-4d61162ebbc9, host 2. The released three-quarter scene passed the whole-client Tower perspective oracle across the original frame, C edit and compositor resize in a single live native Wayland window. The renderer and compositor used software on a virtual output.

## Inputs

Reviewed main 626fba0abf7656525744d9dbb415d89b81b47602. Used git show at that revision to extract playground/examples/downloads/tower-vertex-color-b4f16158-linux-x64.tar.gz. Its 1,300,623 bytes compare identically with release/ in the supplied evidence. SHA-256 a4224b17192a11e506b2e4c0f48c7162b0006dcde655414e017857937a8384ec. All 21 packaged payload hashes passed. Preserved both source copies.

The supplied manifest lists no individual required members. Verified the outer receipt (4,495,236 bytes, a8e4e4cc59b8199c16d84c7595c52ec48f93fc27c39a261d653ca79b26c02241) and all 254 SHA256SUMS entries. The checker and comparison PPMs came from final-three-quarter/ in that receipt. Reused the Sway floating-window configuration from project evidence 154284b7 (sway-input.sha256), with a single 640×400 output, borderless client, scale 1 and 1×1 floating minimum. The checked-in window_reference.tower provides the per-pixel reference used by window_pixels.tower.

## Execution and replay

No desktop session was running. Debian Bookworm packages were downloaded with apt-get download and extracted privately with dpkg-deb -x. The package list and versions are in packages.log. The root was /tmp/vertex-wl-d0076a9d/sys. env.sh, env-client.sh and run-client.sh contain the effective environment, capture and input commands. For compositor startup:

~~~sh
source evidence/env.sh
WLR_RENDERER=pixman sway --unsupported-gpu -d -c "$d/evidence/sway.config"
~~~

In another shell run bash evidence/run-client.sh with the extracted package and checker in the paths specified in that script. The recorded game launch was from the unrelated empty directory with neither SDL video override nor DISPLAY set. The launcher exec'd tower_vulkan_window --bound-vertex --three-quarter. Sway reported a native xdg_shell client. The application selected SDL Wayland and VK_KHR_wayland_surface, llvmpipe (LLVM 15.0.6, 256 bits) / Mesa 22.3.6, family 0 for graphics and presentation, BGRA8 UNORM, FIFO and five swapchain images. The compositor was Sway 1.7 / wlroots 0.15.1 with Pixman and Xwayland disabled. HEADLESS-1 was configured for 60 Hz. The hardware and concurrency settings are in host.log. This was a correctness check with LP_NUM_THREADS=1.

The running ELF was 8822c941cd59a40ccd865cfdd7074940620dfe56b87dfe7e707291f9a9b0e89c. Procfs showed the relocated package as cwd and the mapped bundled SDL 3.2.24 (a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf). Startup reported perspective_vertex.spv (fc6e7255aec78c1d23dd93e13ae3cacd6e9cb5eac28a314650df3fee690f8ad7) and three_quarter_fragment.spv (79d06d1dc93a4795f6d5832af1a864aad3f8874228284072a07027416b8c452c). The startup hashes match the files independently hashed alongside the live process.

Each grim capture covered the entire output. The crop used the observed Sway client rectangle, and the app independently reported the same drawable extent. Run bash replay-crops.sh in this evidence directory with jq, Netpbm and the standard GNU tools on Linux x86-64. It re-extracts each crop, checks the restored desktop, runs the retained Tower checker on both sets of P6 files, and measures the cross-backend differences.

| State | Origin | Drawable | Tower pixels passed | RGB pixels identical to accepted X11 |
| --- | --- | --- | ---: | ---: |
| Original | 80,80 | 64×32 | 2,048 | 2,044 |
| C edit | 80,80 | 64×32 | 2,048 | 2,044 |
| Edited after resize | 16,48 | 192×96 | 18,432 | 18,375 |

The three states had the same focused Sway container 6 and PID 3289557. The C key changed the value-buffer hash, which survived the new 192×96 swapchain. The four red probes read 22/45/26/44 initially and 29/61/28/51 after both edit and resize. All foreground pixels on llvmpipe used the oracle's nearest red code. Across the three accepted NVIDIA RTX 3090 X11 images, 65 pixels used the adjacent permitted red code, one lower than llvmpipe. Every other channel and pixel matched. The X11 captures also passed the same checker on replay.

Sway sent xdg_toplevel.close, the client destroyed the toplevel and surface, exited 0, and disappeared from the Sway tree. The full-output capture after close matched the pre-launch desktop byte for byte. Sway itself exited 0. The IPC exit caller reported a disconnected socket as the compositor shut down.

## Presentation limits and failed trials

The GeForce RTX 3060, NVIDIA 615.71.09, was enumerated. A GLES2 Sway startup explicitly selecting /dev/dri/renderD128 exited 1 on permission denied. Against the working Pixman compositor, the NVIDIA-only game launch returned 1 with “no graphics/present queue pair on selected adapter”. No hardware frame or physical display scanout was established. The successful run used the relocated llvmpipe ICD in lvp.json.

In the first input trial, wtype -k c created a keyboard on the initially keyboardless seat. The trace showed focus enter with a key already held and only its release delivered as a key event. The harness timed out waiting for the edit and terminated that trial. The completed run registered the virtual keyboard before pressing C and recorded both down and up events. The first trial's logs are preserved. No application defect was reproduced or source change needed. This review leaves deployment, publication and any project journal integration to the manager.
