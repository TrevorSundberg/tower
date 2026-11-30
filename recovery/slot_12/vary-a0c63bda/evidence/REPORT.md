# Tower Vulkan scalar f32 varying

Assignment a0c63bda-b3a1-42fc-afe0-3a379602ee0f, host 12. The worker
implemented and tested the two checked Vulkan entry signatures. The reviewed
tip is 268c722ad8c6fd0a82156823a9f1c8c87323b7f4. Its source commit is
f623ce4d5f225608bc5af4369044679369c118bd. The Git bundle requires the
public Tower main commit 1793810e83a088e1d13fcedc27ef028b1c05d4f5.
The shared host checkout retained its own commits and unstaged modification.
A separate main checkout hosted this change. Push access is read-only here.
The rendering manager owns acceptance, publication, hosted inspection and Jenkins.

## Reproduce

From a checkout of the public base with this packet extracted separately,
verify and fetch the incremental bundle. Its main ref includes both local
commits. The receiver test used a fresh repository with only the public
base and compared the resulting tip.

```sh
(cd "$PACKET" && sha256sum -c MANIFEST.sha256)
git bundle verify "$PACKET/source.bundle"
git fetch "$PACKET/source.bundle" main
git log --oneline 1793810e..FETCH_HEAD
```

On the reviewed tree, with Debian-layout LLVM 19, a native x64 GNU SDK,
SPIRV-Tools, Vulkan loader, NVIDIA ICD and Khronos synchronization validation:

```sh
TOWER_BUILD_JOBS=3 ./playground/scripts/build_linux_x64.sh build/smooth-compiler
TOWERC="$PWD/build/smooth-compiler/towerc" \
  scaffolding/examples/shader_vertex_color/check build/smooth-check --smooth
sha256sum build/smooth-check/{vertex.spv,fragment.spv,smooth_vertex.spv,smooth_fragment.spv,capture.rgba,smooth.rgba}
```

The supplied development compiler is in package/linux-x64.tar.gz.
package/distribution.sha256 checks every installed file from its extracted
root. The device run preceded a diagnostic cleanup. package/device-run-towerc
is that original emitter and takes the same resources. The review replay
required byte equality for all four modules and the complete native framebuffer
executable, then regenerated the smooth modules again after relocating the
final distribution. env records the SDK, runtime libraries and paths on host 12.

## Receipt

A positive-height 64×32 RGBA8_UNORM viewport, z=0, w=4, one sample, one
triangle. Two scalar uploads differ only at its second vertex (0.5 to 0.75).
Four interior RGBA samples matched the independent integer barycentric oracle.
Red changed from 28,58,55,79 to 38,80,69,113. Green and blue were zero and
alpha was 255. Both sampled clear pixels matched 17,34,51,255. All 4,096 flat
regression pixels matched the existing oracle. One Vulkan instance opened
one physical and logical device, NVIDIA GeForce RTX 3090, 10de:2204, driver
565.57.01, API 1.3.289. Both submissions completed; host-coherent mapping
followed signaled fences. Validation warnings/errors were zero.

* device/ contains both captures, disassemblies, modules, depfiles, link map
  and executable. Each capture is two tight RGBA frames in draw order.
* gpu-first.log records the full hardware command trace and pixel comparisons.
  The final driver's diagnostic strings appear in review.log.
* provenance/ contains exact tool, source, loader, driver library, layer,
  bootstrap and module checksums. package/verify.log is the fresh extraction.
* measure.sh and timings.tsv contain warm sample order, job widths, CPU
  affinity and wall/user/system seconds plus peak RSS KiB. Row 0 is warm-up.
  The repository journal gives medians, clean-build costs and numeric limits.
* review.sh and review.log cover both old shader targets, malformed source,
  unchanged destinations, simultaneous compilations, final fixture link
  and device input byte identity. relink-check.sh verifies link-only rebuilds.
* sanitizers/ includes link maps, instrumented IR excerpts and launch status.
  The address and thread passes covered the driver and native worker unit.
  TSan had startup failures under container personality restrictions. The
  non-PIE executable completed vertex and fragment at jobs 1 and 4.
  replay.sh and replay.log record an ASan CPU replay and a one-byte negative
  control. UBSan, GPU instrumentation, differing clip w, edge/quantization
  ties, exceptional values, shader float arithmetic, multiple devices, and
  WebGPU execution of this new interface remain unverified.

The source and journal describe the stage contract, ownership and CPU
formula. No on-device timing was claimed.
