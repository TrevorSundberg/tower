# Three-quarter perspective fragment on host 2

Passed. Both visible 64×32 frames matched their queue-completed WebGPU readback, the independent rational three-quarter perspective oracle within its 5/8-code bound, and the packet's Vulkan pair byte for byte. The half-scale WebGPU pair failed the three-quarter oracle with exit 1.

## Revision and inputs

Worker b1ab7616-a5b2-43ba-91ba-ad1f688beb84 used assigned revision 3e17e1da3125d7cf43f60638d1e4dbacea37eab9. The registered 5fb59952 archive was 9,426,462 bytes, SHA-256 00e530b3fb60f9cc252a754c80ab046f9f884e842d572c54284cd2d00c382f32. Its receiver manifest required the archive and listed zero separately extracted members. All 766 inner checksums, 74 compiler-distribution checksums and 193 nested 274cf953 browser checksums passed. Git verified the bundle prerequisite fdc9fd52ad0cf07d772c6623e1afd7647a069508 and tip 8e69e20b2ae33f372df92372f8ded900c4f2c903. Its parent bb8ff1d45efaa8ac37dc4dd78da8fc69dddaf80a supplied literal_factors.tower from the identical local Git object. The relevant sample and checker files match the prior browser revision 3e71fe4b. The run used a scratch copy of the registered scaled site, with fresh fragment.wgsl.

The sealed towerc was 19878dc2e406d6f1e963df400f7163c77280d3a6acc421116c3667391f0f0dbb. Jobs 1 and 4 produced the same 384-byte module, SHA-256 79d06d1dc93a4795f6d5832af1a864aad3f8874228284072a07027416b8c452c. Both matched the packet and passed SPIRV-Tools 2023.1 validation for Vulkan 1.1. The retained naga-wasi-cli 0.1.0 (archive ecbdc446ba96dea8a26b8d89abb2969e3aa6f671f47386734f492e28a1ad1a5c) translated the fresh jobs-1 bytes under Node 24.22.3. Generated and bound 317-byte WGSL both hash to f07c7ae30ef04fcaa7817690a4734525e09e3f916272eecb819f43bf46892d3e.

## Device, submission and display

Chromium 156.0.8078.114 reported NVIDIA GeForce RTX 3060, Ampere, 10de:2504, discrete and non-fallback, Vulkan driver 615.71.09. The packet's native comparison ran on a Quadro RTX 6000. Host 2 used an AMD Ryzen 5 3600 and browser CPU affinity 0–3. A private TigerVNC/Openbox 1440×900 24-bit desktop contained a Chromium 1440×844 viewport at DPR 1. The 64×32 crops began at (32,88) in Chromium and (32,144) on X11.

The trace recorded one pipeline bound for both three-vertex draws. The uploaded position and scalar streams matched the packet, using sint16x2 and float32 at stride four. A four-byte GPU copy from offset 12 to vertex-buffer offset 4 changed the middle vertex red from 0.5 to 0.75. The two texture copies used 256-byte rows, at offsets 0 and 8192, in one submission. The queue completed before mapping 16,384 bytes. Selecting Edited presented the saved edited texture. Canvas and render target used rgba8unorm. The canvas and desktop crops preserved every RGB code. Decoding the X11 RGB screenshot to RGBA supplied opaque alpha. Chromium emulation at DPR 2.625 and 1.375 also matched both frames. The unsigned vertex format control raised the expected validation error. The harness observed zero page and uncaptured GPU errors. browser.log retains Chromium D-Bus diagnostics.

## Pixels

Each frame had 1,888 exact clear pixels (17,34,51,255) and 160 covered pixels with exact GBA (0,0,255). In each frame 156 red codes rounded to nearest and four were one code low. No covered red matched the affine prediction. Maximum red errors from the byte-identical native reference were 357/656 and 319/608 of one code. At (13,6), (17,7), (10,11), (13,13), the desktop reds were 22,45,26,44 before the edit and 29,61,28,51 after it.

| RGBA | SHA-256 |
| --- | --- |
| Original | 39431a20defe4e82485544e3a593aa4a3b2077ea3b613c8a942aea57b8363810 |
| Edited | fc30aa1c3bdb835106ddee03a346015d31c8a80f26ad6283c4363b9e4659d854 |
| Original and edited | 6cf49fee01ee80ff63e35234236a6f75d7bc89b259be177febf0453e8994e3f1 |
| Half-scale negative control | 5cc5f2b694f5f273e04d72ba9403a4c0b6ae0c6dcb6a2505c2e3c151dd6c723c |

All bytes matched the input packet's draw, clean-draw and merged-draw native three_quarter.rgba. Prior unchanged flat vertex/fragment, perspective vertex, smooth fragment and scaled fragment modules at both job widths matched the merged native modules. Prior half-scale, unscaled and flat browser readbacks matched their corresponding native pairs. Those checks reuse the registered images. Coverage is limited to this adapter/browser and virtual display. Physical scanout and GPU timing remain unmeasured. The standard sample required no change. Publication and journal integration belong to the coordinator.

## Reproduction

R is the assigned checkout with locked playground dependencies. P is the verified registered archive extracted. B is the extracted P/prior/browser-evidence.tar.gz. W is an empty scratch directory. Export these paths, CHROMIUM, DISPLAY and XAUTHORITY. Use a headed X11 Chromium, Vulkan-capable driver, SPIRV-Tools, Node with WASI and Pillow with XCB. Chromium and its libraries were unpacked under scratch from the Debian packages in browser-packages.log.

```sh
set -eu
(cd "$P" && sha256sum -c MANIFEST.sha256)
(cd "$P/compiler" && sha256sum -c ../clean-compiler.sha256)
(cd "$B" && sha256sum -c MANIFEST.sha256)
git -C "$R" bundle verify "$P/source.bundle"
cd "$W"
mkdir -p src naga
git -C "$R" archive bb8ff1d45efaa8ac37dc4dd78da8fc69dddaf80a scaffolding/examples/shader_vertex_color/literal_factors.tower | tar xf - -C src
cp -r "$B/site/scaled" site
tar xzf "$B/tools/naga-wasi-cli-0.1.0.tgz" -C naga
for j in 1 4; do
  "$P/compiler/towerc" src/scaffolding/examples/shader_vertex_color/literal_factors.tower --jobs "$j" --target webgpu-spirv --shader-stage fragment --entry three_quarters -o "three_quarters-$j.spv"
  spirv-val --target-env vulkan1.1 "three_quarters-$j.spv"
  cmp "three_quarters-$j.spv" "$P/merged/webgpu-spirv-three_quarters-$j.spv"
done
node naga/package/bin/naga.mjs three_quarters-1.spv site/fragment.wgsl
cmp site/fragment.wgsl "$P/modules/three_quarters.wgsl"
python3 -m http.server 28248 --bind 127.0.0.1 --directory site
# In another shell with the same environment
cd "$W"
taskset -c 0-3 node "$R/scaffolding/examples/shader_fragment/webgpu_check.mjs" http://127.0.0.1:28248/ browser site --perspective "$P/controls/replay"
cmp browser/full/readback.rgba "$P/merged-draw/three_quarter.rgba"
for surface in canvas desktop; do
  cat "browser/full/original.$surface.rgba" "browser/full/edited.$surface.rgba" | cmp - browser/full/readback.rgba
done
rc=0
"$P/controls/replay" "$B/browser-scaled/full/readback.rgba" unequal || rc=$?
test "$rc" -eq 1
```
