# Win64 bound vertex colors, assignment f764fe75, host 11

**Ready for native console review.** Local qualification has three passes: Wine with NVIDIA hardware, Wine with the same Windows SwiftShader ICD as the hosted route, and independent CPU replay. Host 11 runs Debian 12. There is no native Windows console here. The manager controls publication and the normal Windows workflow. Native Windows client geometry, desktop capture, call identities and exit remain pending.

## Manager replay

The pinned-source.bundle prerequisite is public f745e88359a37c1ff526e9cf85ca8fe4f01623c3. Its main tip 22cb040a19124dcd082053429c032ed2693b0dfb built the packaged game and observer. The window sources are identical to f745e883. Window PE SHA-256 is 7e0ecfc598c3e9397da22ba28ba70c6e18f15245ff9714d5dd95287d016d7b6e. The probe digest is 73889027e35df41b037c88d82fbe3609ceac443f49c694128f4f39cf27fe22f8.

review.bundle integrates the source with the concurrent minimize work at ecf751c0 and reconciles public 08645479765724a3cd8a6af93f3ec33a1355237a. The latter is the bundle prerequisite. It includes the six-member vertex-window-win64.zip, separate from generated-draw-win64.zip. The latter retained SHA-256 1066318e84bd22f7ed93372cd7e6b132bfee524fddb8555088fa92e8b2a87734. Use the integrated bundle on main for review. The pinned bundle is the build provenance for the new sealed package.

```sh
sha256sum -c SHA256SUMS
git bundle verify "$PWD/review.bundle"
git fetch /absolute/path/to/review.bundle main
git log --oneline 08645479..FETCH_HEAD
git diff --stat 08645479 FETCH_HEAD
```

On native x64 Windows in a visible console, from the accepted checkout:

```powershell
./scaffolding/examples/vulkan_generated_draw/check_transitions.ps1 -BoundVertexOnly -Report windows-vertex
```

The same native supervisor is selected by the normal windows_transitions.yml manual workflow input `bound_vertex_only=true`. It uses the existing pinned app-local SwiftShader stage and detailed API dump layer. The other two switches are false. The report contains a direct desktop capture on failure whenever the requested geometry was observed, also the command, app/observer exits, shader and mapped module receipts, adapter, swapchain records, input events and raw Vulkan trace. Save the native workflow ID, checkout, ZIP digest and raw artifact. A Windows software pass qualifies the selected CPU ICD. Native vendor hardware requires a suitable WDDM driver.

## Results

| Measured on host 11 | Ordinary desktop | C on same HWND | Same HWND after resize | Exits |
| --- | --- | --- | --- | --- |
| Wine 8 / NVIDIA Quadro RTX 6000 | 64×32 RGB exact | 64×32 RGB exact | 192×96 RGB exact | game 0, probe 0 |
| Wine 8 / Windows SwiftShader Device (Subzero), CPU | 64×32 RGB exact | 64×32 RGB exact | 192×96 RGB exact | game 0, probe 0 |
| Independent CPU replay | 160 left, 192 right, 1696 clear | same mask, two colors exchanged | 1440 left, 1728 right, 15264 clear | 0 |

Host 11 is Xeon E5-2699 v4, 88 visible logical CPUs, cgroup quota 10.56, X11 1440×900 at 60 Hz. Both captures used top-down 32-bit BGRX from a single Win32 BitBlt of the desktop per snapshot. The RGB bytes matched directly. The DIB's fourth byte is retained but does not establish alpha. Original triangle RGB is c50b39 and 119bf5 against clear 112233. Transient pre-presentation snapshots were retried within the bounded observation interval. The final raw files have the same SHA-256 on the two Wine paths. No GPU timing comparison was made.

* Hardware: PID 316, HWND 0x5004c, client (688,434)-(752,466) both small phases then (688,434)-(880,530). NVIDIA 10de:1e78, UUID 26f60f6cead65faf0253a959b2e93a2d, 615.71.10. Wine exposes Win32 WSI and translates to host Xlib. GFXReconstruct recorded 53 successful acquires, 53 two-buffer binds at zero, 53 draws (6,1,0,0), submits and successful presents. Graphics/present family 0, queue 23, command buffer 25, pipeline 41 (modules 39/40), buffers 27/29. Chain 31 images 32/33/34 were acquired and presented 15/14/14 times respectively. Chain 42 images 43/44/45 were acquired and presented 4/3/3 times. All acquired chain/index pairs matched the corresponding present. All 106 fence waits succeeded. Khronos synchronization validation was active, with no warning/error diagnostics.
* Windows software ICD under Wine: PID 292, HWND 0x40050 and the same client rectangles. SwiftShader 1ae0:c0de, driver ID 10/version 20971520, UUID 53776966745368616465725555494400. Win32 surface, two-image chains, BGRA8 UNORM and FIFO. The Windows API dump logged 48 acquire/bind/draw/submit/present sequences and the returned indices, handles and commands. Layer and loader logs are included. API dump alone was enabled. The repeat verified the mapped ICD, loader, layer, game and SDL identities. This path uses the actual SwiftShader Vulkan device and is distinct from the CPU raster oracle.
* CPU: `cpu/replay.tower` reads the checked XY stream and tests oriented edges at each pixel center, including at 192×96. Both captures passed the three frames. LLVM 19 ASan passed the CPU replay. Replacing the last resized pixel's blue byte with zero made the checker exit 1 with one mismatch. The Linux hardware offscreen target matched both original CPU RGBA images, with a signaled fence, coherent host memory and zero validation warnings/errors. The current v1 row and oracle files matched the published 3dd5f11f blobs. Both guarded controls and independent graphics checks passed. The unchanged Win64 app was not sanitizer-instrumented. Native Win64 sanitizer and source-level Tower UBSan are open. The new observer is serial.

## Build and repeat

Set up MinGW, SDL 3.4.20 and vulkan-1.lib per `scaffolding/examples/vulkan_generated_draw/README.md`. Use LLVM/LLD 19 and SPIRV-Tools. Obtain the checked shader compiler package from the authorized Tower Git ref:

```sh
git show b4621a9a:downloads/6626191d-linux-x64.tar.gz > /tmp/tower-6626191d.tar.gz
# Expected 660e6f254df4efa597c2e73d774a27bf2e24b54c2f23ede376fdf6a92c681174
mkdir -p /tmp/tower-6626191d
tar -xzf /tmp/tower-6626191d.tar.gz -C /tmp/tower-6626191d linux-x64
(cd /tmp/tower-6626191d/linux-x64 && sha256sum --quiet -c SHA256SUMS)
export TOWERC=/tmp/tower-6626191d/linux-x64/towerc
scaffolding/examples/build_vulkan_window_win64.sh /tmp/vertex-win64 --bound-vertex
(cd /tmp/vertex-win64 && sha256sum --check /absolute/path/to/win64-inputs.sha256)
```

The last comparison requires 22cb040a. The later integrated branch uses changed compiler/tool inputs and builds different PEs. The extra integrated-build hardware run passed the three desktop phases. Bundle verification, build logs, PE depfiles, package member hashes, raw desktop BGRX, CPU RGBA, and hardware GFXR/decoded calls and software API dump are included. commands/env records the host-specific installed SDK locations. See the repository journal for the matched build measurements. The application loop and launch of the sealed generated-draw archive are unchanged. No CI, publisher credential or Windows host was allocated by this worker.

Full vertex and fragment SPIR-V binaries and all three 24-byte updates were also byte-compared at recorded offsets in the decompressed hardware trace. To reproduce the decompressed offsets, use `gfxrecon-compress hardware-wine/bound.gfxr bound.raw NONE`. The original and swapped color data are in cpu/. A source-only patch against 08645479 is included for inspection. The complete bundle includes the ZIP and both build histories.
